import Foundation
import Observation

public enum NoteStatus: String, Sendable {
    case encrypted = "• ENCRYPTED", saving = "SAVING…", saved = "SAVED"
}

@MainActor @Observable
public final class VaultDetailViewModel {
    public let vaultId: String
    public private(set) var note: String
    public private(set) var noteStatus: NoteStatus = .encrypted

    private let repository: VaultRepository
    private let debounce: Duration
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    public init(vaultId: String, repository: VaultRepository, debounce: Duration = .milliseconds(500)) {
        self.vaultId = vaultId
        self.repository = repository
        self.debounce = debounce
        note = repository.note(for: vaultId)
    }

    /// Nil when a sync removed the vault while its detail was open.
    public var vault: Vault? { repository.vault(id: vaultId) }
    public var isRobbed: Bool { repository.isRobbed(vaultId) }
    public var isBookmarked: Bool { repository.isBookmarked(vaultId) }
    public var statusLabel: String { "STATUS: TARGET \(isRobbed ? "ROBBED" : "UNROBBED")" }
    public var actionLabel: String { isRobbed ? "UNMARK" : "MARK AS ROBBED" }

    public var actionCaption: String {
        let current = repository.robbedVaults.count
        let next = isRobbed ? current - 1 : current + 1
        let verb = isRobbed ? "Unmarking" : "Marking"
        return "\(verb) will update completion stats to \(next)/\(repository.vaults.count)."
    }

    public var briefing: String {
        guard let vault else { return "" }
        return """
        \(AppInfo.name) // \(vault.name)
        Location: \(vault.location)
        Payout: \(vault.payoutLong)
        Entry: \(vault.entryVector)
        Getaway: \(vault.getawayStrategy)
        """
    }

    public func toggleRobbed() { repository.toggleRobbed(vaultId) }
    public func toggleBookmark() { repository.toggleBookmark(vaultId) }

    public func editNote(_ text: String) {
        guard text != note else { return }
        note = text
        noteStatus = .saving
        pendingSave?.cancel()
        pendingSave = Task { [weak self, debounce] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            self?.flushNote()
        }
    }

    /// Writes a pending edit right away. Called when the screen closes or the app leaves the foreground.
    public func flushNote() {
        pendingSave?.cancel()
        pendingSave = nil
        guard noteStatus == .saving else { return }
        repository.updateNote(note, for: vaultId)
        noteStatus = repository.saveError == nil ? .saved : .encrypted
    }
}
