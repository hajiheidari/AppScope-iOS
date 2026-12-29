import Foundation
import CoreMedia

#if canImport(ScreenCaptureKit)
import ScreenCaptureKit

/// iOS 27 introduced ScreenCaptureKit full-display capture with a system picker.
/// Compile with an iOS 27 SDK for this path. The older SDK uses ReplayKit only.
@available(iOS 27.0, *)
final class ModernCapture: NSObject, SCContentSharingPickerObserver, SCStreamOutput, SCStreamDelegate {
    static let shared = ModernCapture()
    private let queue = DispatchQueue(label: "com.goldenleo.appscope.capture")
    private var stream: SCStream?
    private let engine = ScanEngine()

    // Called from a user-initiated button on the main thread.
    func present() {
        let picker = SCContentSharingPicker.shared
        var config = SCContentSharingPickerConfiguration()
        config.allowedPickerModes = [.singleDisplay]
        config.allowsChangingSelectedContent = false
        config.showsCameraControl = false
        config.showsMicrophoneControl = false
        picker.defaultConfiguration = config
        picker.maximumStreamCount = 1
        picker.remove(self)
        picker.add(self)
        picker.isActive = true
        picker.present()
    }

    func stop() {
        queue.async { self.finish(phase: .finished, note: nil) }
    }

    func contentSharingPicker(_ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?) {
        queue.async {
            guard self.stream == nil else { return }
            do {
                try self.engine.start()
                let configuration = SCStreamConfiguration()
                let nativeScale = CGFloat(filter.pointPixelScale)
                let width = filter.contentRect.width * nativeScale
                let height = filter.contentRect.height * nativeScale
                if width > 0, height > 0 {
                    configuration.width = Int(width.rounded())
                    configuration.height = Int(height.rounded())
                }
                configuration.capturesAudio = false
                configuration.minimumFrameInterval = CMTime(value: 1, timescale: 2)
                configuration.queueDepth = 3
                let capture = SCStream(filter: filter, configuration: configuration, delegate: self)
                try capture.addStreamOutput(self, type: .screen, sampleHandlerQueue: self.queue)
                self.stream = capture
                capture.startCapture { error in
                    if let error {
                        self.queue.async {
                            if self.stream === capture {
                                self.finish(phase: .failed, note: error.localizedDescription)
                            }
                        }
                    }
                }
                self.queue.asyncAfter(deadline: .now() + ScanRequest.scanLifetime) {
                    if self.stream === capture {
                        self.finish(phase: .timedOut, note: "Two-minute scan limit reached.")
                    }
                }
            } catch {
                self.finish(phase: .failed, note: error.localizedDescription)
            }
        }
    }

    func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
        // Canceling the picker does not begin capture.
        if stream == nil {
            DispatchQueue.main.async {
                picker.remove(self)
                picker.isActive = false
            }
        }
    }

    func contentSharingPickerStartDidFailWithError(_ error: Error) {
        queue.async {
            // No frame access is granted. Record an error only for the prepared session.
            if self.stream == nil { try? self.engine.start() }
            self.finish(phase: .failed, note: error.localizedDescription)
        }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, self.stream === stream else { return }
        if engine.expired {
            finish(phase: .timedOut, note: "Two-minute scan limit reached.")
            return
        }
        do { try engine.ingest(sampleBuffer) }
        catch { finish(phase: .failed, note: error.localizedDescription) }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async {
            guard self.stream === stream else { return }
            try? self.engine.setPhase(.finished, note: "System screen capture stopped. Review your results.")
            self.stream = nil
            self.deactivatePicker()
        }
    }

    private func finish(phase: ScanPhase, note: String?) {
        try? engine.setPhase(phase, note: note)
        let capture = stream
        stream = nil
        capture?.stopCapture { _ in }
        deactivatePicker()
    }

    private func deactivatePicker() {
        DispatchQueue.main.async {
            let picker = SCContentSharingPicker.shared
            picker.remove(self)
            picker.isActive = false
        }
    }
}
#endif
