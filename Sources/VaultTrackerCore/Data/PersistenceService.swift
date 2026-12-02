import Foundation

public protocol PersistenceServicing: Sendable {
    /// Returns a fresh state when nothing was saved yet or the file is unreadable.
    func loadUserState() -> UserState
    func saveUserState(_ state: UserState) throws
    /// Returns defaults when nothing was saved yet or the file is unreadable.
    func loadSettings() -> AppSettings
    func saveSettings(_ settings: AppSettings) throws
}

/// Stores Codable JSON files in Application Support.
public struct PersistenceService: PersistenceServicing {
    private let directory: URL

    public init(directory: URL = URL.applicationSupportDirectory.appending(path: "VaultTracker")) {
        self.directory = directory
    }

    private var userStateURL: URL { directory.appending(path: "user-state.json") }
    private var settingsURL: URL { directory.appending(path: "settings.json") }

    public func loadUserState() -> UserState {
        guard let data = try? Data(contentsOf: userStateURL) else { return UserState() }
        if let state = try? JSONDecoder().decode(UserState.self, from: data) { return state }
        // Keep the damaged file for inspection instead of silently overwriting it on the next save.
        let backup = directory.appending(path: "user-state.corrupt.json")
        try? FileManager.default.removeItem(at: backup)
        try? FileManager.default.moveItem(at: userStateURL, to: backup)
        return UserState()
    }

    public func saveUserState(_ state: UserState) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: userStateURL, options: .atomic)
    }

    public func loadSettings() -> AppSettings {
        guard let data = try? Data(contentsOf: settingsURL) else { return AppSettings() }
        return (try? JSONDecoder().decode(AppSettings.self, from: data)) ?? AppSettings()
    }

    public func saveSettings(_ settings: AppSettings) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(settings).write(to: settingsURL, options: .atomic)
    }
}
