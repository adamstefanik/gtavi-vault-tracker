import Foundation
import OSLog
import SwiftUI

/// A logger for the VaultTracker module.
let logger: Logger = Logger(subsystem: "com.vaulttracker.vi", category: "VaultTracker")

/// The shared top-level view for the app, loaded from the platform-specific App delegates below.
///
/// The default implementation merely loads the `RootView` for the app and logs a message.
public struct VaultTrackerRootView : View {
    public init() {
    }

    public var body: some View {
        RootView()
            .task {
                logger.info("Vault Tracker VI started")
            }
    }
}

/// Global application delegate functions.
///
/// These functions can update a shared observable object to communicate app state changes to interested views.
public final class VaultTrackerAppDelegate : Sendable {
    public static let shared = VaultTrackerAppDelegate()

    private init() {
    }

    public func onInit() {
        logger.debug("onInit")
    }

    public func onLaunch() {
        logger.debug("onLaunch")
    }

    public func onResume() {
        logger.debug("onResume")
    }

    public func onPause() {
        logger.debug("onPause")
    }

    public func onStop() {
        logger.debug("onStop")
    }

    public func onDestroy() {
        logger.debug("onDestroy")
    }

    public func onLowMemory() {
        logger.debug("onLowMemory")
    }
}
