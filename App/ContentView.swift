import SwiftUI
import ReplayKit
import Combine

@MainActor
final class ScanModel: ObservableObject {
    @Published private(set) var request: ScanRequest?
    @Published private(set) var result: ScanResult?
    @Published var error: String?
    @Published var dismissed: Set<String> = []
    @Published var consent = false

    var groupAvailable: Bool { ScanStore.isAvailable }
    var prepared: Bool {
        guard let request, result == nil else { return false }
        return Date().timeIntervalSince(request.preparedAt) <= ScanRequest.preparationLifetime
    }
    var active: Bool {
        guard let result, result.phase.isActive else { return false }
        return Date().timeIntervalSince(result.startedAt) < ScanRequest.scanLifetime + 30
    }

    func reload() {
        request = ScanStore.request()
        if let snapshot = ScanStore.result(), snapshot.requestID == request?.id {
            result = snapshot
        } else {
            result = nil
        }
    }

    func prepare() {
        guard consent, !active else { return }
        do {
            try ScanStore.clear()
            try ScanStore.saveRequest(ScanRequest(id: UUID(), preparedAt: Date()))
            dismissed.removeAll()
            error = nil
            reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func reset() {
        guard !active else { return }
        do {
            try ScanStore.clear()
            dismissed.removeAll()
            consent = false
            error = nil
            reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    var available: [Candidate] {
        (result?.candidates ?? []).filter { !dismissed.contains($0.id) }
    }
}

struct BroadcastPicker: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: .zero)
        picker.preferredExtension = Bundle.main.object(forInfoDictionaryKey: "BroadcastExtensionIdentifier") as? String
        picker.showsMicrophoneButton = false
        picker.accessibilityLabel = "Open Apple's screen broadcast picker"
        return picker
    }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}

@MainActor
struct ContentView: View {
    @StateObject private var model = ScanModel()
    @State private var search = ""
    @State private var topic = "All"
    @State private var confirmedOnly = false
    @State private var resetConfirmation = false
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var modernAvailable: Bool {
        #if canImport(ScreenCaptureKit)
        if #available(iOS 27.0, *) { return true }
        #endif
        return false
    }

    private var known: Int {
        model.available.filter { AppCatalog.topic(for: $0.name) != nil }.count
    }
    private var categories: [String] {
        let all = model.available.flatMap { candidate -> [String] in
            guard let item = AppCatalog.topic(for: candidate.name) else { return [AppCatalog.unknown] }
            return [item.title] + item.tags
        }
        return ["All"] + Set(all).sorted()
    }
    private var filtered: [Candidate] {
        model.available.filter { candidate in
            let item = AppCatalog.topic(for: candidate.name)
            let topics = item.map { [$0.title] + $0.tags } ?? [AppCatalog.unknown]
            let content = ([candidate.name, item?.purpose ?? ""] + topics).joined(separator: " ")
            return (topic == "All" || topics.contains(topic)) &&
                (search.isEmpty || content.localizedCaseInsensitiveContains(search)) &&
                (!confirmedOnly || candidate.observations >= 2)
        }
    }

    private var export: String {
        let heading = "AppScope scan — proposed app names (review before using)\n"
        let stats = "\(model.available.count) names, \(known) starter-catalog matches\n"
        return heading + stats + model.available.map { item in
            "\(item.name) | \(AppCatalog.topic(for: item.name)?.title ?? AppCatalog.unknown) | \(item.observations) frames"
        }.joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    hero
                    if !model.groupAvailable { signingWarning }
                    else { scanCard }
                    if let snapshot = model.result {
                        report(snapshot)
                        resultList
                    }
                    VStack(alignment: .leading, spacing: 7) {
                        Label("Private by design", systemImage: "lock.shield")
                            .font(.headline)
                        Text("Frames are processed on-device and discarded. No video, audio, network requests or analytics. Only candidate names and scan counters are saved locally. The system broadcast can see the entire screen, so stay in App Library and stop before opening anything else.")
                            .font(.footnote).foregroundStyle(.secondary)
                        Text("Starter catalog: \(AppCatalog.catalogCount) local app names and aliases. This experiment does not query the App Store or guarantee an installed-app inventory.")
                            .font(.caption).foregroundStyle(.secondary)
                    }.padding(.bottom, 8)
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("AppScope")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if model.request != nil && !model.active {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Reset") { resetConfirmation = true }
                    }
                }
            }
            .confirmationDialog("Erase local scan results?", isPresented: $resetConfirmation, titleVisibility: .visible) {
                Button("Erase", role: .destructive) {
                    model.reset()
                    topic = "All"
                    search = ""
                }
            }
        }
        .onAppear { model.reload() }
        .onReceive(timer) { _ in model.reload() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { model.reload() }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "viewfinder")
                    .font(.system(size: 29, weight: .semibold))
                    .foregroundStyle(Color.cyan)
                Spacer()
                Text("PoC 0.1").font(.caption.monospaced()).foregroundStyle(.white.opacity(0.8))
            }
            Text("Understand your apps.")
                .font(.system(size: 31, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text("Scan your iPhone’s alphabetical App Library and discover what your apps are for.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.83))
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Color(red: 0.055, green: 0.12, blue: 0.23),
                                    Color(red: 0.10, green: 0.28, blue: 0.39)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var signingWarning: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Signing setup required", systemImage: "exclamationmark.triangle.fill")
                .font(.headline).foregroundStyle(.orange)
            Text("The shared App Group is unavailable. Assign the same Apple Developer team and App Group to the AppScope app and its broadcast extension in Xcode.")
                .font(.subheadline)
        }.panel()
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Scan your apps", systemImage: "square.stack.3d.up")
                    .font(.headline)
                Spacer()
                if model.active {
                    Text("LIVE").font(.caption.bold()).foregroundStyle(.red)
                }
            }

            if model.active {
                Text("Go to App Library, tap its search field, then scroll the alphabetical list slowly. Stop using the system screen sharing or recording control, then return here.")
                #if canImport(ScreenCaptureKit)
                if #available(iOS 27.0, *), modernAvailable {
                    Button("Stop scan") { ModernCapture.shared.stop() }
                        .buttonStyle(.borderedProminent).tint(.teal)
                }
                #endif
                Text("Keep the scan under two minutes.")
                    .font(.subheadline)
                if let snapshot = model.result {
                    if Date().timeIntervalSince(snapshot.updatedAt) > 12 {
                        Label("No recent frame updates. Check the system recording indicator.", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange)
                    }
                    Text("Suggested names: \(snapshot.candidates.count)  •  Maximum duration: 2 minutes")
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 9) {
                    step("1", "Prepare a scan and open the system screen capture picker.")
                    step("2", modernAvailable ? "Choose the entire display and confirm, then go Home and swipe to App Library." : "Confirm Start Broadcast, go Home and swipe to App Library.")
                    step("3", "Tap App Library search, keep the screen portrait, then scroll slowly (about one screen every 2 seconds).")
                    step("4", modernAvailable ? "Stop from the system sharing control or return here and tap Stop scan." : "Stop recording from Control Center or the red indicator. Return here to review.")
                }
                if !model.prepared {
                    Toggle("I understand screen capture is system-wide. I will scan only App Library.", isOn: $model.consent)
                        .font(.subheadline)
                        .toggleStyle(SwitchToggleStyle(tint: .teal))
                    Button {
                        model.prepare()
                        topic = "All"
                        search = ""
                    } label: {
                        Label(model.result == nil ? "Prepare scan" : "Prepare new scan", systemImage: "viewfinder")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 7)
                    }
                    .buttonStyle(.borderedProminent).tint(.teal)
                    .disabled(!model.consent)
                    if model.result != nil {
                        Text("Starting a new scan replaces the prior scan. Export it first if needed.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 8) {
                        #if canImport(ScreenCaptureKit)
                        if #available(iOS 27.0, *) {
                            Button {
                                ModernCapture.shared.present()
                            } label: {
                                Label("Start screen scan", systemImage: "record.circle")
                                    .frame(maxWidth: .infinity)
                            }.buttonStyle(.borderedProminent).tint(.teal)
                        } else {
                            BroadcastPicker().frame(width: 60, height: 60)
                            Text("Tap the broadcast icon").font(.headline)
                        }
                        #else
                        BroadcastPicker().frame(width: 60, height: 60)
                        Text("Tap the broadcast icon").font(.headline)
                        #endif
                        Text("Confirm in Apple's system picker. Preparation expires after 2 minutes.")
                            .font(.caption).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }.frame(maxWidth: .infinity).padding(14)
                        .background(Color.teal.opacity(0.11))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }

            if let error = model.error {
                Label(error, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(.red)
            }
        }.panel()
    }

    private func step(_ number: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number).font(.caption.bold()).frame(width: 24, height: 24)
                .background(Color.teal.opacity(0.12)).foregroundStyle(.teal).clipShape(Circle())
            Text(description).font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func report(_ snapshot: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Scan results").font(.headline)
                Spacer()
                Text(snapshot.phase.rawValue).font(.caption.bold()).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                metric("\(model.available.count)", "Found")
                metric("\(known)", "Classified")
                metric("\(snapshot.acceptedFrames)/\(snapshot.sampledFrames)", "List frames")
            }
            if let note = snapshot.note {
                Text(note).font(.caption).foregroundStyle(.orange)
            }
            if snapshot.sampledFrames > 4 && snapshot.acceptedFrames == 0 {
                Text("No alphabetical list frames recognized. Use the English App Library search list, not the folder grid, and scroll slowly. Older/newer iOS layouts may fail this experiment.")
                    .font(.footnote).foregroundStyle(.orange)
            }
            if !model.available.isEmpty {
                ShareLink(item: export) {
                    Label("Share name list", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.bordered)
            }
        }.panel()
    }

    private func metric(_ value: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.title2.bold().monospacedDigit()).minimumScaleFactor(0.6).lineLimit(1)
            Text(title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }.frame(maxWidth: .infinity).padding(.vertical, 11)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 11))
    }

    private var resultList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your app candidates").font(.title3.bold())
            Text("Review OCR errors. An app can appear in multiple topics; unknown names are not guessed.")
                .font(.caption).foregroundStyle(.secondary)
            TextField("Search names or uses", text: $search)
                .textFieldStyle(.roundedBorder)
            Picker("Topic", selection: $topic) {
                ForEach(categories, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.menu).tint(.teal)
            Toggle("Only names seen in 2+ frames", isOn: $confirmedOnly).font(.subheadline)

            if filtered.isEmpty {
                Text("No matching names yet.").font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 12)
            }
            ForEach(filtered) { candidate in
                let item = AppCatalog.topic(for: candidate.name)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: item == nil ? "questionmark.app" : "app.badge.checkmark")
                        .font(.title2).foregroundStyle(item == nil ? Color.secondary : Color.teal)
                        .frame(width: 33)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(candidate.name).font(.headline)
                        Text(item?.title ?? AppCatalog.unknown).font(.caption.bold()).foregroundStyle(.teal)
                        if let item {
                            Text(item.purpose).font(.subheadline).foregroundStyle(.secondary)
                            if !item.tags.isEmpty {
                                Text(item.tags.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Text("Seen in \(candidate.observations) frame(s) • OCR \(Int(candidate.confidence * 100))%")
                            .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 3)
                    Button {
                        model.dismissed.insert(candidate.id)
                        if !categories.contains(topic) { topic = "All" }
                    } label: {
                        Image(systemName: "xmark.circle").foregroundStyle(.secondary).padding(5)
                    }.buttonStyle(.plain).accessibilityLabel("Hide OCR candidate \(candidate.name)")
                }
                Divider()
            }
            if !model.dismissed.isEmpty {
                Button("Restore hidden candidates") { model.dismissed.removeAll() }
                    .font(.footnote)
            }
        }.panel()
    }
}

private extension View {
    func panel() -> some View {
        self.padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 19))
    }
}
