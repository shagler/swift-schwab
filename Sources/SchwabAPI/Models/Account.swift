
import Foundation

public struct AccountNumberHash: Codable {
    public let accountNumber: String
    public let hashValue: String
}

// Internal envelope matching the JSON structure {"securitiesAccount": {...}}
struct AccountWrapper: Decodable {
    let securitiesAccount: Account
}

public struct Account: Codable {
    public let type: AccountType
    public let accountNumber: String
    public let roundTrips: Int
    public let isDayTrader: Bool
    public let isClosingOnlyRestricted: Bool
    public let positions: [Position]?
    public let currentBalances: AccountBalances?
    public let initialBalances: AccountBalances?

    public enum AccountType: String, Codable {
        case margin = "MARGIN"
        case cash = "CASH"
    }
}

public struct AccountBalances: Codable {
    public let cashBalance: Double
    public let liquidationValue: Double
    public let buyingPower: Double?
    public let equity: Double?
    public let longMarketValue: Double?
    public let shortMarketValue: Double?
    public let pendingDeposits: Double?
    public let availableFundsNonMarginableTrade: Double?
    public let maintenanceRequirement: Double?
    public let marginBalance: Double?
}
