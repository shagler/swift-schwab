
import Foundation

public struct Transaction: Codable {
    public let activityId: Int
    public let time: String
    public let type: TransactionType
    public let status: String
    public let netAmount: Double
    public let tradeDate: String?
    public let settlementDate: String?
    public let description: String?
    public let transferItems: [TransferItem]

    public enum TransactionType: String, Codable {
        case trade = "TRADE"
        case dividendOrInterest = "DIVIDEND_OR_INTEREST"
        case achReceipt = "ACH_RECEIPT"
        case achDisbursement = "ACH_DISBURSEMENT"
        case cashReceipt = "CASH_RECEIPT"
        case cashDisbursement = "CASH_DISBURSEMENT"
        case electronicFund = "ELECTRONIC_FUND"
        case wireOut = "WIRE_OUT"
        case wireIn = "WIRE_IN"
        case journal = "JOURNAL"
        case memorandum = "MEMORANDUM"
        case marginCall = "MARGIN_CALL"
        case moneyMarket = "MONEY_MARKET"
        case smaAdjustment = "SMA_ADJUSTMENT"
    }
}

public struct TransferItem: Codable {
    public let instrument: Instrument
    public let amount: Double?
    public let cost: Double?
    public let price: Double?
    public let feeType: String?
    public let positionEffect: String?
}
