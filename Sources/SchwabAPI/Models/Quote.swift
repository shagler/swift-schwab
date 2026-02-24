
import Foundation

public struct QuoteResponse: Decodable {
    public let symbol: String
    public let assetMainType: String?
    public let assetSubType: String?
    public let realtime: Bool?
    public let quote: QuoteData?
}

public struct QuoteData: Decodable {
    public let askPrice: Double?
    public let bidPrice: Double?
    public let lastPrice: Double?
    public let openPrice: Double?
    public let highPrice: Double?
    public let lowPrice: Double?
    public let closePrice: Double?
    public let netChange: Double?
    public let netPercentChange: Double?
    public let totalVolume: Int?
    public let week52High: Double?
    public let week52Low: Double?
    public let mark: Double?
    public let tradeTime: Int?
    public let quoteTime: Int?

    private enum CodingKeys: String, CodingKey {
        case askPrice, bidPrice, lastPrice, openPrice, highPrice, lowPrice, closePrice
        case netChange, netPercentChange, totalVolume, mark, tradeTime, quoteTime
        case week52High = "52WeekHigh"
        case week52Low = "52WeekLow"
    }
}
