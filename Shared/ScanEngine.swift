import Foundation
import Vision
import ImageIO
import CoreMedia

/// Called from a serial capture callback/queue. Never retains video frames.
final class ScanEngine {
    private(set) var result: ScanResult?
    private var names: [String: Candidate] = [:]
    private var lastSample = Date.distantPast

    var active: Bool { result?.phase.isActive == true }
    var expired: Bool {
        guard let result else { return false }
        return Date().timeIntervalSince(result.startedAt) >= ScanRequest.scanLifetime
    }

    func start() throws {
        guard let request = ScanStore.request(),
              Date().timeIntervalSince(request.preparedAt) >= 0,
              Date().timeIntervalSince(request.preparedAt) <= ScanRequest.preparationLifetime,
              ScanStore.result()?.requestID != request.id else {
            throw NSError(domain: "AppScope", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Open AppScope and prepare a new scan first."
            ])
        }
        names = [:]
        lastSample = .distantPast
        let now = Date()
        result = ScanResult(requestID: request.id, startedAt: now, updatedAt: now, phase: .scanning)
        try persist()
    }

    func setPhase(_ phase: ScanPhase, note: String? = nil) throws {
        guard active else { return }
        result?.phase = phase
        result?.note = note
        try persist()
    }

    func ingest(_ sampleBuffer: CMSampleBuffer, orientation: CGImagePropertyOrientation = .up) throws {
        guard active, !expired,
              Date().timeIntervalSince(lastSample) >= 0.65,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastSample = Date()
        result?.sampledFrames += 1
        autoreleasepool {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .fast
            request.recognitionLanguages = ["en-US"]
            request.usesLanguageCorrection = false
            request.minimumTextHeight = 0.008
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
                let lines = (request.results ?? []).compactMap { observation -> TextLine? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return TextLine(text: candidate.string, confidence: Double(candidate.confidence), bounds: observation.boundingBox)
                }
                let filtered = FrameFilter.extract(lines)
                if !filtered.isEmpty {
                    result?.acceptedFrames += 1
                    let unique = Dictionary(grouping: filtered, by: { NameNormalizer.key($0.text) })
                    for (key, group) in unique {
                        guard let best = group.max(by: { $0.confidence < $1.confidence }) else { continue }
                        if var existing = names[key] {
                            existing.observations += 1
                            if best.confidence > existing.confidence {
                                existing.name = best.text
                                existing.confidence = best.confidence
                            }
                            names[key] = existing
                        } else {
                            names[key] = Candidate(name: best.text, observations: 1, confidence: best.confidence)
                        }
                    }
                }
                result?.note = nil
            } catch {
                result?.note = "OCR could not process a frame. Continue slowly in portrait."
            }
        }
        try persist()
    }

    private func persist() throws {
        guard var snapshot = result else { return }
        snapshot.updatedAt = Date()
        snapshot.candidates = names.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        result = snapshot
        try ScanStore.saveResult(snapshot)
    }
}
