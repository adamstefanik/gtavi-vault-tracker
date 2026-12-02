import Foundation

public enum SecurityTier: String, Codable, Sendable {
    case low = "LOW SEC", med = "MED SEC", high = "HIGH SEC"

    public var number: Int {
        switch self {
        case .low: 1
        case .med: 2
        case .high: 3
        }
    }

    public var shortLabel: String { "TIER \(number)" }

    public var longLabel: String {
        let name = switch self {
        case .low: "Low"
        case .med: "Medium"
        case .high: "High"
        }
        return "Tier \(number) (\(name))"
    }
}

public enum BaseStatus: String, Codable, Sendable {
    case readyForBreach = "READY FOR BREACH", primeTarget = "PRIME TARGET", locked = "LOCKED"
}

public enum Priority: String, Codable, Sendable {
    case alpha = "ALPHA", bravo = "BRAVO", charlie = "CHARLIE"
}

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
    public let window: String?
    public let timeEst: String?
    public let tag: String?
    public let tagColor: String?
    public let description: String

    public var id: Int { step }
}

public struct Vault: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let contractNo: Int
    public let name: String
    public let location: String
    public let region: String
    public let securityTier: SecurityTier
    public let baseStatus: BaseStatus
    public let priority: Priority
    public let payoutMin: Int
    public let payoutMax: Int
    public let swatResponseSeconds: Int
    public let cctvCameras: Int
    public let armoredGuards: Int
    public let entryVector: String
    public let lootType: String
    public let getawayStrategy: String
    public let defaultIntelNote: String
    public let coordinates: Coordinate
    public let heistPlan: [HeistStep]
}

extension Vault {
    /// Share of the loot left after the fence takes a cut.
    public static let fenceReturnPercent = 85

    public var displayCode: String { "#" + id.uppercased() }
    public var payoutShort: String { "$\(payoutMin / 1000)k – $\(payoutMax / 1000)k" }
    public var payoutLong: String { "\(Money.format(payoutMin)) – \(Money.format(payoutMax))" }
    public var cleanCash: Int { (payoutMin + payoutMax) * Self.fenceReturnPercent / 200 }

    public func displayStatus(isRobbed: Bool) -> String {
        isRobbed ? "ROBBED" : baseStatus.rawValue
    }
}

public enum Money {
    public static func format(_ amount: Int) -> String {
        "$" + amount.formatted(.number.locale(Locale(identifier: "en_US")))
    }
}
