import Foundation

public enum POIType: String, Codable, Sendable {
    case safe, atm
}

public struct POI: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let type: POIType
    public let coordinates: Coordinate
}

public enum CatalogError: Error, Equatable {
    case noVaults, duplicateIds, missingBundledFile
}

public struct Catalog: Codable, Equatable, Sendable {
    public let version: Int
    public let updatedAt: String
    public let vaults: [Vault]
    public let pois: [POI]

    /// Decodes and validates a catalog from any source (bundle, cache, network).
    public static func decode(_ data: Data) throws -> Catalog {
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        guard !catalog.vaults.isEmpty else { throw CatalogError.noVaults }
        guard Set(catalog.vaults.map(\.id)).count == catalog.vaults.count else { throw CatalogError.duplicateIds }
        return catalog
    }
}
