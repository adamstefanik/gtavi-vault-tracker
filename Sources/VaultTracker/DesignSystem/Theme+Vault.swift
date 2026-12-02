import SwiftUI
import VaultTrackerCore

extension SecurityTier {
    /// Badge color: HIGH red, MED orange, LOW teal (§7.4).
    var color: Color {
        switch self {
        case .high: Theme.securityHigh
        case .med: Theme.securityMed
        case .low: Theme.securityLow
        }
    }
}
