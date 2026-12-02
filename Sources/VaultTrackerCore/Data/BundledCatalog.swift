import Foundation

/// Catalog shipped inside the app. Used until a cached or remote one is available.
public enum BundledCatalog {
    public static func load() throws -> Catalog {
        guard let url = Bundle.module.url(forResource: "vaults", withExtension: "json") else {
            throw CatalogError.missingBundledFile
        }
        return try Catalog.decode(Data(contentsOf: url))
    }
}
