import Foundation

public struct Coordinate: Codable, Equatable, Sendable {
    public let lat: Double
    public let lng: Double

    public init(lat: Double, lng: Double) {
        self.lat = lat
        self.lng = lng
    }
}

public struct HeistStep: Codable, Equatable, Identifiable, Sendable {
    public let step: Int
    public let title: String
    public let description: String

    public var id: Int { step }
}

public struct Vault: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let location: String
    public let region: String
    public let payoutMin: Int
    public let payoutMax: Int
    public let swatResponseSeconds: Int
    public let backEntryPossible: Bool?
    public let lootType: String
    public let getawayStrategy: String
    public let coordinates: Coordinate
    public let heistPlan: [HeistStep]
}

extension Vault {
    public var backEntryLabel: String {
        switch backEntryPossible {
        case true?: "YES"
        case false?: "NO"
        case nil: "UNKNOWN"
        }
    }
    public var payoutShort: String { "$\(payoutMin / 1000)k – $\(payoutMax / 1000)k" }
    public var payoutLong: String { "\(Money.format(payoutMin)) – \(Money.format(payoutMax))" }
}

public enum Money {
    public static func format(_ amount: Int) -> String {
        "$" + amount.formatted(.number.locale(Locale(identifier: "en_US")))
    }
}
