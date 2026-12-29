import Foundation
import ReplayKit
import ImageIO
import CoreMedia

/// Compatibility capture path for pre-iOS 27 devices.
final class SampleHandler: RPBroadcastSampleHandler {
    private let engine = ScanEngine()
    private var stopped = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        do { try engine.start() }
        catch { endWithMessage(error.localizedDescription) }
    }

    override func broadcastPaused() {
        guard !stopped else { return }
        do { try engine.setPhase(.paused) }
        catch { endWithMessage(error.localizedDescription) }
    }

    override func broadcastResumed() {
        guard !stopped else { return }
        do { try engine.setPhase(.scanning) }
        catch { endWithMessage(error.localizedDescription) }
    }

    override func broadcastFinished() {
        stopped = true
        try? engine.setPhase(.finished)
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard !stopped, engine.active else { return }
        if engine.expired {
            try? engine.setPhase(.timedOut, note: "Two-minute scan limit reached. Review your names.")
            endWithMessage("AppScope scan completed (2-minute limit).")
            return
        }
        guard sampleBufferType == .video else { return } // audio is never processed
        var orientation: CGImagePropertyOrientation = .up
        if let number = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString,
                                       attachmentModeOut: nil) as? NSNumber,
           let attached = CGImagePropertyOrientation(rawValue: number.uint32Value) {
            orientation = attached
        }
        do { try engine.ingest(sampleBuffer, orientation: orientation) }
        catch { endWithMessage(error.localizedDescription) }
    }

    private func endWithMessage(_ message: String) {
        guard !stopped else { return }
        stopped = true
        finishBroadcastWithError(NSError(domain: "AppScope", code: 1,
            userInfo: [NSLocalizedDescriptionKey: message]))
    }
}
