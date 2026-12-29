# On-device acceptance checklist
Use a physical device(s), English iOS, portrait. Record model, OS version, Xcode version and build number.
- [ ] App opens; group is available.
- [ ] No scan starts without consent + prepared session + system confirmation.
- [ ] Cancel the system picker: no new capture begins.
- [ ] Start capture, go to Home, enter App Library search list.
- [ ] Scroll 20–30 known app rows slowly; stop using system control.
- [ ] Counters show sampled and accepted frames; named candidates are shown.
- [ ] Compare actual visible apps to proposed names; record false positives and omissions.
- [ ] Topic filter: check an installed known photo editor and an unlisted app.
- [ ] Check one program with a secondary tag under both topics.
- [ ] Test repeated frames do not duplicate names.
- [ ] Stop immediately, repeat, reset, relaunch; old names must not mix with a new scan.
- [ ] No files other than request/result JSON should be written by capture logic; no network.
- [ ] Confirm system screen capture is stopped; repeat for both OS capture paths if available.
- [ ] Validate app on current Xcode, modern iOS 27 SDK, and App Store Connect before any TestFlight availability claim.

Record: total visibly scanned / correct matches / wrong matches / omitted / seconds / sampled frames / accepted frames / unexpected system errors. Never share personal screenshots to diagnose without redaction.
