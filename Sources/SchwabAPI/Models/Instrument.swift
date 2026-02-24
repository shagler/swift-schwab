
import Foundation

public struct Instrument: Codable {
    public let symbol: String
    public let assetType: AssetType
    public let description: String?
    public let cusip: String?
    public let netChange: Double?

    public enum AssetType: String, Codable {
        case equity = "EQUITY"
        case option = "OPTION"
        case mutualFund = "MUTUAL_FUND"
        case fixedIncome = "FIXED_INCOME"
        case cashEquivalent = "CASH_EQUIVALENT"
        case index = "INDEX"
        case currency = "CURRENCY"
    }
}
