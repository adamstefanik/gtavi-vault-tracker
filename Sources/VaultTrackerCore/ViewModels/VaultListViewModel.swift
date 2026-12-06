import Foundation
import Observation

@MainActor @Observable
public final class VaultListViewModel {
    public static let trophyGoal = 5

    /// Incremented when the trophy unlocks, so the view can play its effect exactly once.
    public private(set) var trophyUnlockCount = 0

    private let repository: VaultRepository

    public init(repository: VaultRepository) {
        self.repository = repository
    }

    public var phase: LoadPhase { repository.phase }
    public var cleared: Int { repository.robbedVaults.count }

    public var trophyCount: Int { min(cleared, Self.trophyGoal) }
    public var trophyProgress: Double { Double(trophyCount) / Double(Self.trophyGoal) }
    public var isTrophyUnlocked: Bool { cleared >= Self.trophyGoal }
    public var trophyCaption: String {
        if isTrophyUnlocked { return "UNLOCKED" }
        let remaining = Self.trophyGoal - trophyCount
        return "\(remaining) more \(remaining == 1 ? "target" : "targets") to unlock trophy"
    }

    public var vaults: [Vault] { repository.vaults }

    public func isRobbed(_ vault: Vault) -> Bool { repository.isRobbed(vault.id) }
    public func isBookmarked(_ vault: Vault) -> Bool { repository.isBookmarked(vault.id) }
    public func status(of vault: Vault) -> String { vault.displayStatus(isRobbed: isRobbed(vault)) }

    public func toggleRobbed(_ vault: Vault) {
        let wasUnlocked = isTrophyUnlocked
        repository.toggleRobbed(vault.id)
        if isTrophyUnlocked && !wasUnlocked { trophyUnlockCount += 1 }
    }

    /// Text of the unobtrusive banner, nil when there is nothing to report.
    public var syncBanner: String? {
        switch repository.syncStatus {
        case .offline: "OFFLINE // CACHED INTEL"
        case .failed: "SYNC FAILED // CACHED INTEL"
        case .idle, .syncing, .synced: nil
        }
    }

    public func sync() async { await repository.sync() }
}
