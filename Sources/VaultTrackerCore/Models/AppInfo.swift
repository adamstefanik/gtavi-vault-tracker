import Foundation

public enum AppInfo {
    public static let name = "VAULT TRACKER VI"
    public static let disclaimer = "Unofficial fan project. Not affiliated with Rockstar Games."
    public static let authors = ["Adam S. Štefánik", "Samuel Kouřil"]

    /// "0.0.1 (1)" from the app bundle.
    public static func versionLabel(bundle: Bundle = .main) -> String {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}
