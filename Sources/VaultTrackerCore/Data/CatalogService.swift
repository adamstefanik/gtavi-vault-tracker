import Foundation

public enum CatalogSyncError: Error, Equatable {
    case offline, badStatus(Int), invalidData
}

/// The network boundary, replaced by a stub in tests.
public protocol HTTPClient: Sendable {
    func get(_ url: URL) async throws -> (data: Data, status: Int)
}

public struct URLSessionHTTPClient: HTTPClient {
    private let session: URLSession

    public init(timeout: TimeInterval = 10) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = timeout
        configuration.timeoutIntervalForResource = timeout
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    public func get(_ url: URL) async throws -> (data: Data, status: Int) {
        let (data, response) = try await session.data(from: url)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

public protocol CatalogServicing: Sendable {
    func fetchRemote() async throws -> Catalog
    /// Nil when nothing was cached yet or the cache is unreadable.
    func cachedCatalog() -> Catalog?
    func saveToCache(_ catalog: Catalog) throws
    func lastSync() -> Date?
    func saveLastSync(_ date: Date) throws
}

public struct CatalogService: CatalogServicing {
    public static let endpoint =
        "https://raw.githubusercontent.com/adamstefanik/gtavi-vault-tracker/main/api/vaults.json"

    private let endpoint: String
    private let client: any HTTPClient
    private let directory: URL

    public init(
        endpoint: String = CatalogService.endpoint,
        client: any HTTPClient = URLSessionHTTPClient(),
        directory: URL = URL.applicationSupportDirectory.appending(path: "VaultTracker")
    ) {
        self.endpoint = endpoint
        self.client = client
        self.directory = directory
    }

    private var cacheURL: URL { directory.appending(path: "catalog.json") }
    private var lastSyncURL: URL { directory.appending(path: "last-sync.json") }

    public func fetchRemote() async throws -> Catalog {
        guard let url = URL(string: endpoint) else { throw CatalogSyncError.invalidData }
        let response: (data: Data, status: Int)
        do {
            response = try await client.get(url)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is URLError {
            throw CatalogSyncError.offline
        }
        guard response.status == 200 else { throw CatalogSyncError.badStatus(response.status) }
        do {
            return try Catalog.decode(response.data)
        } catch {
            throw CatalogSyncError.invalidData
        }
    }

    public func cachedCatalog() -> Catalog? {
        (try? Data(contentsOf: cacheURL)).flatMap { try? Catalog.decode($0) }
    }

    public func saveToCache(_ catalog: Catalog) throws { try write(catalog, to: cacheURL) }

    public func lastSync() -> Date? {
        (try? Data(contentsOf: lastSyncURL)).flatMap { try? JSONDecoder().decode([Date].self, from: $0).first }
    }

    public func saveLastSync(_ date: Date) throws { try write([date], to: lastSyncURL) }

    private func write(_ value: some Encodable, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }
}
