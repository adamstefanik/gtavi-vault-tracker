#if DEBUG
import Foundation
import VaultTrackerCore

/// Debug-only launch arguments for checking screens in the simulator without tapping, e.g.
/// `simctl launch booted <bundle id> -VTStartTab map -VTSelectVault vl-094`.
@MainActor
enum DebugLaunchOptions {
    static func apply(shell: AppShellViewModel, map: MapViewModel) {
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: "VTStartTab"), let tab = AppTab(rawValue: raw) {
            shell.select(tab)
        }
        if let id = defaults.string(forKey: "VTSelectVault") {
            map.select(id)
        }
    }
}
#endif
