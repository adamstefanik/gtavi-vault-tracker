import Foundation

/// What the user did. Stored only on the device and never touched by a catalog sync.
public struct UserState: Codable, Equatable, Sendable {
    public var robbedIds: Set<String> = []
    public var robbedAt: [String: Date] = [:]
    public var bookmarkedIds: Set<String> = []
    public var intelNotes: [String: String] = [:]
    public var waypointId: String?
    /// Vaults whose heist window reminder is switched on.
    public var reminderIds: Set<String> = []

    public init() {}

    /// Missing keys fall back to defaults, so files from older versions stay readable.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        robbedIds = try values.decodeIfPresent(Set<String>.self, forKey: .robbedIds) ?? []
        robbedAt = try values.decodeIfPresent([String: Date].self, forKey: .robbedAt) ?? [:]
        bookmarkedIds = try values.decodeIfPresent(Set<String>.self, forKey: .bookmarkedIds) ?? []
        intelNotes = try values.decodeIfPresent([String: String].self, forKey: .intelNotes) ?? [:]
        waypointId = try values.decodeIfPresent(String.self, forKey: .waypointId)
        reminderIds = try values.decodeIfPresent(Set<String>.self, forKey: .reminderIds) ?? []
    }
}
