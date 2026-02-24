
import AuthenticationServices
import Foundation

/// The main entry point for the Schwab API SDK.
///
/// Initialize with your app's Schwab developer credentials, then call
/// `authenticate(presentationContextProvider:)` to begin the OAuth2 flow.
///
/// ```swift
/// let schwab = SchwabAPI(
///     clientId: "your_client_id",
///     clientSecret: "your_client_secret",
///     redirectURI: "your-app://oauth/callback"
/// )
///
/// // On iOS/macOS, from a view controller or window scene:
/// try await schwab.authenticate(presentationContextProvider: self)
///
/// let accounts = try await schwab.fetchAccounts()
/// ```
public final class SchwabAPI {
    private let oauthManager: OAuthManager
    private let apiClient: APIClient

    public init(clientId: String, clientSecret: String, redirectURI: String) {
        let oauth = OAuthManager(clientId: clientId, clientSecret: clientSecret, redirectURI: redirectURI)
        self.oauthManager = oauth
        self.apiClient = APIClient(oauthManager: oauth)
    }

    // MARK: - Authentication

    /// Whether the client currently holds a valid access token.
    public var isAuthenticated: Bool {
        oauthManager.isAuthenticated
    }

    /// Launches a browser-based OAuth2 flow via `ASWebAuthenticationSession`.
    ///
    /// Must be called on the main thread. Pass `self` as the `presentationContextProvider`
    /// from your `UIViewController` (iOS) or `NSWindowController` (macOS).
    @MainActor
    public func authenticate(
        presentationContextProvider: ASWebAuthenticationPresentationContextProviding
    ) async throws {
        try await oauthManager.authenticate(presentationContextProvider: presentationContextProvider)
    }

    /// Manually refreshes the access token using the stored refresh token.
    public func refreshTokens() async throws {
        try await oauthManager.refreshTokens()
    }

    // MARK: - Account Numbers

    /// Returns the account number to hash mapping for all linked accounts.
    ///
    /// Use the `hashValue` from each result as the `accountHash` parameter in subsequent calls.
    public func fetchAccountNumbers() async throws -> [AccountNumberHash] {
        return try await apiClient.fetchAccountNumbers()
    }

    // MARK: - Accounts

    /// Returns all linked brokerage accounts.
    ///
    /// - Parameter includePositions: When `true`, each account includes its current positions.
    public func fetchAccounts(includePositions: Bool = false) async throws -> [Account] {
        return try await apiClient.fetchAccounts(includePositions: includePositions)
    }

    /// Returns a specific account by its hash value.
    ///
    /// - Parameters:
    ///   - accountHash: The hash value from `fetchAccountNumbers()`.
    ///   - includePositions: When `true`, the account includes its current positions.
    public func fetchAccount(
        accountHash: String,
        includePositions: Bool = false
    ) async throws -> Account {
        return try await apiClient.fetchAccount(accountHash: accountHash, includePositions: includePositions)
    }

    // MARK: - Orders

    /// Returns orders for a specific account.
    ///
    /// - Parameters:
    ///   - accountHash: The account's hash value.
    ///   - maxResults: Maximum number of orders to return.
    ///   - fromEnteredTime: ISO-8601 start date filter (e.g. `"2024-01-01T00:00:00.000Z"`).
    ///   - toEnteredTime: ISO-8601 end date filter.
    ///   - status: Filter by order status.
    public func fetchOrders(
        accountHash: String,
        maxResults: Int? = nil,
        fromEnteredTime: String? = nil,
        toEnteredTime: String? = nil,
        status: Order.OrderStatus? = nil
    ) async throws -> [Order] {
        return try await apiClient.fetchOrders(
            accountHash: accountHash,
            maxResults: maxResults,
            fromEnteredTime: fromEnteredTime,
            toEnteredTime: toEnteredTime,
            status: status
        )
    }

    /// Places a new order for a specific account.
    ///
    /// - Parameters:
    ///   - order: The order details.
    ///   - accountHash: The account's hash value.
    public func placeOrder(_ order: OrderRequest, accountHash: String) async throws {
        try await apiClient.placeOrder(order, accountHash: accountHash)
    }

    /// Cancels an existing order.
    ///
    /// - Parameters:
    ///   - orderId: The ID of the order to cancel.
    ///   - accountHash: The account's hash value.
    public func cancelOrder(orderId: Int, accountHash: String) async throws {
        try await apiClient.cancelOrder(orderId: orderId, accountHash: accountHash)
    }

    // MARK: - Market Data

    /// Returns quotes for one or more symbols.
    ///
    /// - Parameter symbols: Ticker symbols to quote (e.g. `["AAPL", "MSFT"]`).
    /// - Returns: A dictionary keyed by symbol.
    public func fetchQuotes(symbols: [String]) async throws -> [String: QuoteResponse] {
        return try await apiClient.fetchQuotes(symbols: symbols)
    }

    // MARK: - Transactions

    /// Returns transaction history for an account.
    ///
    /// - Parameters:
    ///   - accountHash: The account's hash value.
    ///   - startDate: ISO-8601 start date (e.g. `"2024-01-01T00:00:00.000Z"`).
    ///   - endDate: ISO-8601 end date.
    ///   - types: Comma-separated transaction types to filter (e.g. `"TRADE,DIVIDEND_OR_INTEREST"`).
    ///   - symbol: Filter transactions involving a specific symbol.
    public func fetchTransactions(
        accountHash: String,
        startDate: String? = nil,
        endDate: String? = nil,
        types: String? = nil,
        symbol: String? = nil
    ) async throws -> [Transaction] {
        return try await apiClient.fetchTransactions(
            accountHash: accountHash,
            startDate: startDate,
            endDate: endDate,
            types: types,
            symbol: symbol
        )
    }
}
