# AppScope PoC 0.1.0

Golden Leo Technology — private iPhone feasibility prototype. See **README_FA.md** for Persian setup and TestFlight instructions.

## Build
Open AppScope.xcodeproj in Xcode with the iOS 27 SDK (or newer) for both capture paths. Deployment target is iOS 16, experimental. Select a real iPhone to test capture. Assign the same paid Apple Developer team and App Group to AppScope and AppScopeBroadcast. Change IDs in Config/BuildSettings.xcconfig if needed; register corresponding app identifiers and group in the developer account. No third-party packages.

The iOS 27 path uses ScreenCaptureKit with the system picker and screen-capture background mode. Older iOS versions use a ReplayKit Broadcast Upload Extension; this legacy API is deprecated in newer SDKs. The code does not use private APIs, direct installed-app enumeration or automated access without consent. The result is a heuristic OCR candidate list, not an authoritative inventory.

## Architecture
- App/ContentView.swift: consent, scan flow, counters, topic filtering, local candidate review and manual share.
- App/ModernCapture.swift: iOS 27 full-display capture and stop control.
- Extension/SampleHandler.swift: pre-iOS 27 ReplayKit sample buffer handler.
- Shared/ScanEngine.swift: throttled Vision text recognition and deduplication.
- Shared/FrameFilter.swift: conservative English App Library list geometry/header/index gate.
- Shared/ScanModels.swift: local JSON in app group; no frame or audio storage.
- Shared/AppCatalog.swift: small offline starter directory with multi-topic tags, unknown category; no network or LLM.
- Tests: synthetic filter smoke test and unsigned Xcode build script for a Mac.

## Checks
Run on any platform:
```sh
python3 Tests/verify_static.py
```
Run on a Mac with Xcode:
```sh
bash Tests/run_mac_checks.sh
```

The structural check passed in Linux when packaged. Swift compilation and capture on a physical iPhone have not been performed. A device test and possibly SDK-compatibility fixes are necessary before releasing.

## Privacy / test scope
No frames, audio, microphone access or video recording files are retained or transmitted. ReplayKit may receive audio buffers, which are ignored. The iOS 27 stream requests screen video only. An explicit on-device scan consent and system picker are required. Only candidate strings, confidence, occurrence/frame counters and scan state are stored; user can reset. The layout heuristic does not prove App Library identity: avoid viewing private material while capturing. The system sharing indicator must be checked when stopping. App Store approval of this use case is unverified. Do not distribute publicly until real-world privacy and App Review requirements are evaluated.
