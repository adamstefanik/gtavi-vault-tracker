import SwiftUI
import VaultTrackerCore

extension SecurityTier {
    /// Badge color: HIGH red, MED orange, LOW teal.
    var color: Color {
        switch self {
        case .high: Theme.securityHigh
        case .med: Theme.securityMed
        case .low: Theme.securityLow
        }
    }
}
