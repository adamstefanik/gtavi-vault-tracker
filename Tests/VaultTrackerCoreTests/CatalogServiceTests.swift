import Foundation
import XCTest
@testable import VaultTrackerCore

private struct StubClient: HTTPClient {
    let result: @Sendable () throws -> (data: Data, status: Int)
    func get(_ url: URL) async throws -> (data: Data, status: Int) { try result() }
}

final class CatalogServiceTests: XCTestCase {
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    override func tearDown() { try? FileManager.default.removeItem(at: directory) }

    private func service(_ result: @escaping @Sendable () throws -> (data: Data, status: Int)) -> CatalogService {
        CatalogService(client: StubClient(result: result), directory: directory)
    }

    private func assertFetch(_ service: CatalogService, throws expected: CatalogSyncError) async {
        do {
            _ = try await service.fetchRemote()
            XCTFail("expected \(expected)")
        } catch {
            XCTAssertEqual(error as? CatalogSyncError, expected)
        }
    }

    func testFetchDecodesCatalog() async throws {
        let data = try JSONEncoder().encode(makeCatalog(version: 7, ["a"]))
        let catalog = try await service { (data, 200) }.fetchRemote()
        XCTAssertEqual(catalog.version, 7)
    }

    func testFetchErrors() async {
        await assertFetch(service { throw URLError(.notConnectedToInternet) }, throws: .offline)
        await assertFetch(service { throw URLError(.timedOut) }, throws: .offline)
        await assertFetch(service { (Data(), 404) }, throws: .badStatus(404))
        await assertFetch(service { (Data("<html>".utf8), 200) }, throws: .invalidData)
    }

    func testCacheRoundTrip() throws {
        let service = service { (Data(), 500) }
        XCTAssertNil(service.cachedCatalog())
        XCTAssertNil(service.lastSync())
        try service.saveToCache(makeCatalog(version: 3, ["a"]))
        try service.saveLastSync(Date(timeIntervalSinceReferenceDate: 5))
        XCTAssertEqual(service.cachedCatalog()?.version, 3)
        XCTAssertEqual(service.lastSync(), Date(timeIntervalSinceReferenceDate: 5))
    }

    func testDamagedCacheIsIgnored() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: directory.appending(path: "catalog.json"))
        XCTAssertNil(service { (Data(), 500) }.cachedCatalog())
    }
}
