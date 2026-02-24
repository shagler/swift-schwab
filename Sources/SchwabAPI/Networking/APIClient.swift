
import Foundation

final class APIClient {
    private let oauthManager: OAuthManager
    private let throttler: APIThrottler
    private let session: URLSessionProtocol

    private let traderBase = "https://api.schwabapi.com/trader/v1"
    private let marketBase = "https://api.schwabapi.com/marketdata/v1"

    init(oauthManager: OAuthManager, session: URLSessionProtocol = URLSession.shared) {
        self.oauthManager = oauthManager
        self.throttler = APIThrottler(minimumInterval: 0.5)
        self.session = session
    }

    // MARK: - Account Numbers

    func fetchAccountNumbers() async throws -> [AccountNumberHash] {
        return try await get(path: "/accounts/accountNumbers", base: traderBase)
    }

    // MARK: - Accounts

    func fetchAccounts(includePositions: Bool = false) async throws -> [Account] {
        var queryItems: [URLQueryItem] = []
        if includePositions {
            queryItems.append(URLQueryItem(name: "fields", value: "positions"))
        }
        let wrappers: [AccountWrapper] = try await get(
            path: "/accounts", base: traderBase, queryItems: queryItems
        )
        return wrappers.map { $0.securitiesAccount }
    }

    func fetchAccount(accountHash: String, includePositions: Bool = false) async throws -> Account {
        var queryItems: [URLQueryItem] = []
        if includePositions {
            queryItems.append(URLQueryItem(name: "fields", value: "positions"))
        }
        let wrapper: AccountWrapper = try await get(
            path: "/accounts/\(accountHash)", base: traderBase, queryItems: queryItems
        )
        return wrapper.securitiesAccount
    }

    // MARK: - Orders

    func fetchOrders(
        accountHash: String,
        maxResults: Int? = nil,
        fromEnteredTime: String? = nil,
        toEnteredTime: String? = nil,
        status: Order.OrderStatus? = nil
    ) async throws -> [Order] {
        var queryItems: [URLQueryItem] = []
        if let max = maxResults {
            queryItems.append(URLQueryItem(name: "maxResults", value: String(max)))
        }
        if let from = fromEnteredTime {
            queryItems.append(URLQueryItem(name: "fromEnteredTime", value: from))
        }
        if let to = toEnteredTime {
            queryItems.append(URLQueryItem(name: "toEnteredTime", value: to))
        }
        if let s = status {
            queryItems.append(URLQueryItem(name: "status", value: s.rawValue))
        }
        return try await get(
            path: "/accounts/\(accountHash)/orders", base: traderBase, queryItems: queryItems
        )
    }

    func placeOrder(_ order: OrderRequest, accountHash: String) async throws {
        let bodyData = try encodeBody(order)
        try await post(path: "/accounts/\(accountHash)/orders", base: traderBase, bodyData: bodyData)
    }

    func cancelOrder(orderId: Int, accountHash: String) async throws {
        try await delete(path: "/accounts/\(accountHash)/orders/\(orderId)", base: traderBase)
    }

    // MARK: - Market Data

    func fetchQuotes(symbols: [String]) async throws -> [String: QuoteResponse] {
        let queryItems = [URLQueryItem(name: "symbols", value: symbols.joined(separator: ","))]
        return try await get(path: "/quotes", base: marketBase, queryItems: queryItems)
    }

    // MARK: - Transactions

    func fetchTransactions(
        accountHash: String,
        startDate: String? = nil,
        endDate: String? = nil,
        types: String? = nil,
        symbol: String? = nil
    ) async throws -> [Transaction] {
        var queryItems: [URLQueryItem] = []
        if let start = startDate {
            queryItems.append(URLQueryItem(name: "startDate", value: start))
        }
        if let end = endDate {
            queryItems.append(URLQueryItem(name: "endDate", value: end))
        }
        if let t = types {
            queryItems.append(URLQueryItem(name: "types", value: t))
        }
        if let sym = symbol {
            queryItems.append(URLQueryItem(name: "symbol", value: sym))
        }
        return try await get(
            path: "/accounts/\(accountHash)/transactions", base: traderBase, queryItems: queryItems
        )
    }

    // MARK: - Private request helpers

    private func get<T: Decodable>(
        path: String,
        base: String,
        queryItems: [URLQueryItem] = []
    ) async throws -> T {
        await throttler.throttle()
        let token = try await oauthManager.validAccessToken()
        let request = try buildRequest(
            method: "GET", path: path, base: base, queryItems: queryItems, token: token, bodyData: nil
        )
        let (data, response) = try await performRequest(request)
        return try decode(T.self, from: data, response: response)
    }

    private func post(
        path: String,
        base: String,
        bodyData: Data? = nil
    ) async throws {
        await throttler.throttle()
        let token = try await oauthManager.validAccessToken()
        let request = try buildRequest(
            method: "POST", path: path, base: base, queryItems: [], token: token, bodyData: bodyData
        )
        let (data, response) = try await performRequest(request)
        try checkResponse(response, data: data)
    }

    private func delete(path: String, base: String) async throws {
        await throttler.throttle()
        let token = try await oauthManager.validAccessToken()
        let request = try buildRequest(
            method: "DELETE", path: path, base: base, queryItems: [], token: token, bodyData: nil
        )
        let (data, response) = try await performRequest(request)
        try checkResponse(response, data: data)
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }
    }

    private func buildRequest(
        method: String,
        path: String,
        base: String,
        queryItems: [URLQueryItem],
        token: String,
        bodyData: Data?
    ) throws -> URLRequest {
        var components = URLComponents(string: base + path)
        if !queryItems.isEmpty {
            components?.queryItems = queryItems
        }
        guard let url = components?.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let bodyData = bodyData {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData
        }
        return request
    }

    private func checkResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        let body = String(data: data, encoding: .utf8)
        switch http.statusCode {
        case 200...299:
            break
        case 401:
            throw APIError.notAuthenticated
        case 429:
            throw APIError.rateLimitExceeded
        case 400...499:
            throw APIError.httpError(statusCode: http.statusCode, body: body)
        default:
            throw APIError.serverError(statusCode: http.statusCode, body: body)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data, response: URLResponse) throws -> T {
        try checkResponse(response, data: data)
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    private func encodeBody<T: Encodable>(_ value: T) throws -> Data {
        do {
            return try JSONEncoder().encode(value)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
