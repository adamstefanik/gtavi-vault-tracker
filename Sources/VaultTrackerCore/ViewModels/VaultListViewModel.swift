import Foundation
import Observation

public enum VaultFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "ALL", available = "AVAILABLE", robbed = "ROBBED", highSec = "HIGH SEC"
    public var id: String { rawValue }
}

@MainActor @Observable
public final class VaultListViewModel {
    public static let trophyGoal = 5

    public var filter: VaultFilter = .all
    public var searchText = ""
    /// Incremented when the trophy unlocks, so the view can play its effect exactly once.
    public private(set) var trophyUnlockCount = 0

    private let repository: VaultRepository

    public init(repository: VaultRepository) {
        self.repository = repository
    }

    public var phase: LoadPhase { repository.phase }
    public var total: Int { repository.vaults.count }
    public var cleared: Int { repository.robbedVaults.count }
    public var clearedLabel: String { "\(cleared) / \(total) CLEARED" }

    public var completionProgress: Double { total == 0 ? 0 : Double(cleared) / Double(total) }
    public var completionLabel: String { "\(Int((completionProgress * 100).rounded()))%" }

    public var trophyCount: Int { min(cleared, Self.trophyGoal) }
    public var trophyProgress: Double { Double(trophyCount) / Double(Self.trophyGoal) }
    public var trophyLabel: String { "\(trophyCount)/\(Self.trophyGoal)" }
    public var isTrophyUnlocked: Bool { cleared >= Self.trophyGoal }
    public var trophyCaption: String {
        if isTrophyUnlocked { return "UNLOCKED" }
        let remaining = Self.trophyGoal - trophyCount
        return "\(remaining) more \(remaining == 1 ? "target" : "targets") to unlock trophy"
    }

    public var cleanCashLabel: String {
        Money.format(repository.robbedVaults.reduce(0) { $0 + $1.cleanCash })
    }

    public var visibleVaults: [Vault] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return vaults(for: filter).filter {
            query.isEmpty || $0.name.localizedStandardContains(query) || $0.location.localizedStandardContains(query)
        }
    }

    public func label(for filter: VaultFilter) -> String { "\(filter.rawValue) (\(vaults(for: filter).count))" }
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

    private func vaults(for filter: VaultFilter) -> [Vault] {
        switch filter {
        case .all: repository.vaults
        case .available: repository.vaults.filter { !repository.isRobbed($0.id) }
        case .robbed: repository.robbedVaults
        case .highSec: repository.vaults.filter { $0.securityTier == .high }
        }
    }
}
