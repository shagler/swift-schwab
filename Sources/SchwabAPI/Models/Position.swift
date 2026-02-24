
import Foundation

public struct Position: Codable {
    public let shortQuantity: Double
    public let longQuantity: Double
    public let settledLongQuantity: Double
    public let settledShortQuantity: Double
    public let averagePrice: Double
    public let marketValue: Double
    public let maintenanceRequirement: Double?
    public let currentDayProfitLoss: Double?
    public let currentDayProfitLossPercentage: Double?
    public let longOpenProfitLoss: Double?
    public let averageLongPrice: Double?
    public let instrument: Instrument
}
