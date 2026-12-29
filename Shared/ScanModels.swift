import Foundation

/// Both targets use the same App Group. No captured pictures or recordings are written.
struct ScanRequest: Codable {
    let id: UUID
    let preparedAt: Date
    static let preparationLifetime: TimeInterval = 120
    static let scanLifetime: TimeInterval = 120
}

enum ScanPhase: String, Codable {
    case scanning, paused, finished, timedOut, failed
    var isActive: Bool { self == .scanning || self == .paused }
}

struct Candidate: Codable, Identifiable {
    var name: String
    var observations: Int
    var confidence: Double
    var id: String { NameNormalizer.key(name) }
}

struct ScanResult: Codable {
    let requestID: UUID
    let startedAt: Date
    var updatedAt: Date
    var phase: ScanPhase
    var sampledFrames = 0
    var acceptedFrames = 0
    var candidates: [Candidate] = []
    var note: String? = nil
}

enum ScanStore {
    static var groupID: String? {
        Bundle.main.object(forInfoDictionaryKey: "AppGroupIdentifier") as? String
    }

    static var directory: URL? {
        guard let groupID else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    static var isAvailable: Bool { directory != nil }

    enum StoreError: LocalizedError {
        case noGroup
        var errorDescription: String? {
            "App Group unavailable. Check signing and the App Groups capability in both Xcode targets."
        }
    }

    static func request() -> ScanRequest? { read("request.json", as: ScanRequest.self) }
    static func result() -> ScanResult? { read("result.json", as: ScanResult.self) }
    static func saveRequest(_ request: ScanRequest) throws { try write(request, name: "request.json") }
    static func saveResult(_ result: ScanResult) throws { try write(result, name: "result.json") }

    static func clear() throws {
        guard let directory else { throw StoreError.noGroup }
        for name in ["request.json", "result.json"] {
            let url = directory.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
            }
        }
    }

    private static func read<T: Decodable>(_ name: String, as type: T.Type) -> T? {
        guard let directory,
              let data = try? Data(contentsOf: directory.appendingPathComponent(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func write<T: Encodable>(_ value: T, name: String) throws {
        guard let directory else { throw StoreError.noGroup }
        let data = try JSONEncoder().encode(value)
        try data.write(to: directory.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
