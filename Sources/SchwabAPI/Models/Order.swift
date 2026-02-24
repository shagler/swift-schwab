
import Foundation

public struct Order: Codable {
    public let orderId: Int
    public let status: OrderStatus
    public let quantity: Double
    public let filledQuantity: Double
    public let remainingQuantity: Double
    public let price: Double?
    public let stopPrice: Double?
    public let orderType: OrderType
    public let session: Session
    public let duration: Duration
    public let enteredTime: String
    public let closeTime: String?
    public let orderLegCollection: [OrderLeg]

    public enum OrderStatus: String, Codable {
        case awaitingParentOrder = "AWAITING_PARENT_ORDER"
        case awaitingCondition = "AWAITING_CONDITION"
        case awaitingManualReview = "AWAITING_MANUAL_REVIEW"
        case accepted = "ACCEPTED"
        case pendingActivation = "PENDING_ACTIVATION"
        case queued = "QUEUED"
        case working = "WORKING"
        case rejected = "REJECTED"
        case pendingCancel = "PENDING_CANCEL"
        case cancelled = "CANCELLED"
        case filled = "FILLED"
        case expired = "EXPIRED"
        case replaced = "REPLACED"
        case pendingReplace = "PENDING_REPLACE"
        case new = "NEW"
        case unknown = "UNKNOWN"
    }

    public enum OrderType: String, Codable {
        case market = "MARKET"
        case limit = "LIMIT"
        case stop = "STOP"
        case stopLimit = "STOP_LIMIT"
        case trailingStop = "TRAILING_STOP"
        case marketOnClose = "MARKET_ON_CLOSE"
        case exercise = "EXERCISE"
        case trailingStopLimit = "TRAILING_STOP_LIMIT"
        case netDebit = "NET_DEBIT"
        case netCredit = "NET_CREDIT"
        case netZero = "NET_ZERO"
        case limitOnClose = "LIMIT_ON_CLOSE"
    }

    public enum Session: String, Codable {
        case normal = "NORMAL"
        case am = "AM"
        case pm = "PM"
        case seamless = "SEAMLESS"
    }

    public enum Duration: String, Codable {
        case day = "DAY"
        case goodTillCancel = "GOOD_TILL_CANCEL"
        case fillOrKill = "FILL_OR_KILL"
        case immediateOrCancel = "IMMEDIATE_OR_CANCEL"
        case endOfWeek = "END_OF_WEEK"
        case endOfMonth = "END_OF_MONTH"
        case nextEndOfMonth = "NEXT_END_OF_MONTH"
        case unknown = "UNKNOWN"
    }
}

public struct OrderLeg: Codable {
    public let instruction: Instruction
    public let quantity: Double
    public let instrument: Instrument

    public enum Instruction: String, Codable {
        case buy = "BUY"
        case sell = "SELL"
        case buyToCover = "BUY_TO_COVER"
        case sellShort = "SELL_SHORT"
        case buyToOpen = "BUY_TO_OPEN"
        case buyToClose = "BUY_TO_CLOSE"
        case sellToOpen = "SELL_TO_OPEN"
        case sellToClose = "SELL_TO_CLOSE"
        case exchange = "EXCHANGE"
    }
}

// MARK: - Order request types (for placing orders)

public struct OrderRequest: Encodable {
    public let orderType: Order.OrderType
    public let session: Order.Session
    public let duration: Order.Duration
    public let orderStrategyType: String
    public let price: Double?
    public let orderLegCollection: [OrderLegRequest]

    public init(
        orderType: Order.OrderType,
        session: Order.Session,
        duration: Order.Duration,
        orderStrategyType: String = "SINGLE",
        price: Double? = nil,
        orderLegCollection: [OrderLegRequest]
    ) {
        self.orderType = orderType
        self.session = session
        self.duration = duration
        self.orderStrategyType = orderStrategyType
        self.price = price
        self.orderLegCollection = orderLegCollection
    }
}

public struct OrderLegRequest: Encodable {
    public let instruction: OrderLeg.Instruction
    public let quantity: Double
    public let instrument: InstrumentRequest

    public init(instruction: OrderLeg.Instruction, quantity: Double, instrument: InstrumentRequest) {
        self.instruction = instruction
        self.quantity = quantity
        self.instrument = instrument
    }
}

public struct InstrumentRequest: Encodable {
    public let symbol: String
    public let assetType: Instrument.AssetType

    public init(symbol: String, assetType: Instrument.AssetType) {
        self.symbol = symbol
        self.assetType = assetType
    }
}
