import XCTest
@testable import SchwabAPI

final class SchwabAPITests: XCTestCase {

    // MARK: - Helpers

    private func makeClient(mock: MockURLSession) -> APIClient {
        let oauth = OAuthManager(clientId: "test_id", clientSecret: "test_secret", redirectURI: "test://callback")
        oauth.setTokensForTesting(accessToken: "test_access_token")
        return APIClient(oauthManager: oauth, session: mock)
    }

    // MARK: - Account Numbers

    func testFetchAccountNumbers() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        [
            {"accountNumber": "12345678", "hashValue": "abc123hash"},
            {"accountNumber": "87654321", "hashValue": "xyz789hash"}
        ]
        """)
        let client = makeClient(mock: mock)

        let result = try await client.fetchAccountNumbers()

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].accountNumber, "12345678")
        XCTAssertEqual(result[0].hashValue, "abc123hash")
        XCTAssertEqual(result[1].accountNumber, "87654321")
    }

    // MARK: - Accounts

    func testFetchAccounts() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        [
            {
                "securitiesAccount": {
                    "type": "CASH",
                    "accountNumber": "12345678",
                    "roundTrips": 0,
                    "isDayTrader": false,
                    "isClosingOnlyRestricted": false,
                    "currentBalances": {
                        "cashBalance": 10000.0,
                        "liquidationValue": 10000.0
                    }
                }
            }
        ]
        """)
        let client = makeClient(mock: mock)

        let accounts = try await client.fetchAccounts()

        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(accounts[0].accountNumber, "12345678")
        XCTAssertEqual(accounts[0].type, .cash)
        XCTAssertEqual(accounts[0].currentBalances?.cashBalance, 10000.0)
    }

    func testFetchAccountsWithPositionsAddsQueryParam() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "[]")
        let client = makeClient(mock: mock)

        _ = try? await client.fetchAccounts(includePositions: true)

        XCTAssertEqual(mock.requestsReceived.count, 1)
        let url = mock.requestsReceived[0].url!
        XCTAssertTrue(url.query?.contains("fields=positions") ?? false)
    }

    func testFetchAccountByHash() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        {
            "securitiesAccount": {
                "type": "MARGIN",
                "accountNumber": "99999999",
                "roundTrips": 2,
                "isDayTrader": false,
                "isClosingOnlyRestricted": false
            }
        }
        """)
        let client = makeClient(mock: mock)

        let account = try await client.fetchAccount(accountHash: "testhash123")

        XCTAssertEqual(account.accountNumber, "99999999")
        XCTAssertEqual(account.type, .margin)
        XCTAssertEqual(account.roundTrips, 2)
    }

    // MARK: - Orders

    func testFetchOrders() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        [
            {
                "orderId": 1001,
                "status": "WORKING",
                "quantity": 10.0,
                "filledQuantity": 0.0,
                "remainingQuantity": 10.0,
                "orderType": "LIMIT",
                "session": "NORMAL",
                "duration": "DAY",
                "enteredTime": "2024-01-15T10:00:00.000Z",
                "orderLegCollection": [
                    {
                        "instruction": "BUY",
                        "quantity": 10.0,
                        "instrument": {
                            "symbol": "AAPL",
                            "assetType": "EQUITY"
                        }
                    }
                ]
            }
        ]
        """)
        let client = makeClient(mock: mock)

        let orders = try await client.fetchOrders(accountHash: "testhash")

        XCTAssertEqual(orders.count, 1)
        XCTAssertEqual(orders[0].orderId, 1001)
        XCTAssertEqual(orders[0].status, .working)
        XCTAssertEqual(orders[0].orderType, .limit)
        XCTAssertEqual(orders[0].orderLegCollection.count, 1)
        XCTAssertEqual(orders[0].orderLegCollection[0].instrument.symbol, "AAPL")
    }

    func testPlaceOrderSendsPostWithBody() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 201)
        let client = makeClient(mock: mock)

        let order = OrderRequest(
            orderType: .limit,
            session: .normal,
            duration: .day,
            price: 150.0,
            orderLegCollection: [
                OrderLegRequest(
                    instruction: .buy,
                    quantity: 5,
                    instrument: InstrumentRequest(symbol: "AAPL", assetType: .equity)
                )
            ]
        )
        try await client.placeOrder(order, accountHash: "testhash")

        XCTAssertEqual(mock.requestsReceived.count, 1)
        let request = mock.requestsReceived[0]
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertNotNil(request.httpBody)
    }

    func testCancelOrderSendsDelete() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200)
        let client = makeClient(mock: mock)

        try await client.cancelOrder(orderId: 9999, accountHash: "testhash")

        XCTAssertEqual(mock.requestsReceived.count, 1)
        let request = mock.requestsReceived[0]
        XCTAssertEqual(request.httpMethod, "DELETE")
        XCTAssertTrue(request.url?.path.contains("9999") ?? false)
    }

    // MARK: - Market Data

    func testFetchQuotes() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        {
            "AAPL": {
                "symbol": "AAPL",
                "assetMainType": "EQUITY",
                "realtime": true,
                "quote": {
                    "lastPrice": 182.50,
                    "bidPrice": 182.48,
                    "askPrice": 182.52,
                    "totalVolume": 55000000
                }
            }
        }
        """)
        let client = makeClient(mock: mock)

        let quotes = try await client.fetchQuotes(symbols: ["AAPL"])

        XCTAssertNotNil(quotes["AAPL"])
        XCTAssertEqual(quotes["AAPL"]?.symbol, "AAPL")
        XCTAssertEqual(quotes["AAPL"]?.quote?.lastPrice, 182.50)
        XCTAssertEqual(quotes["AAPL"]?.quote?.totalVolume, 55000000)
    }

    func testFetchQuotesSendsSymbolsAsQueryParam() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "{}")
        let client = makeClient(mock: mock)

        _ = try? await client.fetchQuotes(symbols: ["AAPL", "MSFT"])

        let url = mock.requestsReceived[0].url!
        XCTAssertTrue(url.query?.contains("AAPL") ?? false)
        XCTAssertTrue(url.query?.contains("MSFT") ?? false)
    }

    // MARK: - Transactions

    func testFetchTransactions() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: """
        [
            {
                "activityId": 5001,
                "time": "2024-01-15T14:30:00.000Z",
                "type": "TRADE",
                "status": "VALID",
                "netAmount": -1825.00,
                "transferItems": [
                    {
                        "instrument": {
                            "symbol": "AAPL",
                            "assetType": "EQUITY"
                        },
                        "amount": 10.0,
                        "cost": -1825.00,
                        "price": 182.50
                    }
                ]
            }
        ]
        """)
        let client = makeClient(mock: mock)

        let transactions = try await client.fetchTransactions(accountHash: "testhash")

        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(transactions[0].activityId, 5001)
        XCTAssertEqual(transactions[0].type, .trade)
        XCTAssertEqual(transactions[0].netAmount, -1825.00)
        XCTAssertEqual(transactions[0].transferItems.count, 1)
        XCTAssertEqual(transactions[0].transferItems[0].instrument.symbol, "AAPL")
    }

    // MARK: - Authentication Header

    func testAuthorizationHeaderIsSet() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "[]")
        let client = makeClient(mock: mock)

        _ = try? await client.fetchAccountNumbers()

        XCTAssertEqual(mock.requestsReceived.count, 1)
        let authHeader = mock.requestsReceived[0].value(forHTTPHeaderField: "Authorization")
        XCTAssertEqual(authHeader, "Bearer test_access_token")
    }

    // MARK: - Error Handling

    func test401ThrowsNotAuthenticated() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 401, json: "{\"error\": \"Unauthorized\"}")
        let client = makeClient(mock: mock)

        do {
            _ = try await client.fetchAccountNumbers()
            XCTFail("Expected error to be thrown")
        } catch APIError.notAuthenticated {
            // expected
        } catch {
            XCTFail("Expected .notAuthenticated, got \(error)")
        }
    }

    func test429ThrowsRateLimitExceeded() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 429, json: "{\"error\": \"Too Many Requests\"}")
        let client = makeClient(mock: mock)

        do {
            _ = try await client.fetchAccountNumbers()
            XCTFail("Expected error to be thrown")
        } catch APIError.rateLimitExceeded {
            // expected
        } catch {
            XCTFail("Expected .rateLimitExceeded, got \(error)")
        }
    }

    func test500ThrowsServerError() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 500, json: "{\"error\": \"Internal Server Error\"}")
        let client = makeClient(mock: mock)

        do {
            _ = try await client.fetchAccountNumbers()
            XCTFail("Expected error to be thrown")
        } catch APIError.serverError(let code, _) {
            XCTAssertEqual(code, 500)
        } catch {
            XCTFail("Expected .serverError, got \(error)")
        }
    }

    func testMalformedJSONThrowsDecodingError() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "{ this is not valid json }")
        let client = makeClient(mock: mock)

        do {
            _ = try await client.fetchAccountNumbers()
            XCTFail("Expected decoding error")
        } catch APIError.decodingError {
            // expected
        } catch {
            XCTFail("Expected .decodingError, got \(error)")
        }
    }

    func testNetworkErrorWrapped() async throws {
        let mock = MockURLSession()
        mock.throwError(URLError(.notConnectedToInternet))
        let client = makeClient(mock: mock)

        do {
            _ = try await client.fetchAccountNumbers()
            XCTFail("Expected network error")
        } catch APIError.networkError {
            // expected
        } catch {
            XCTFail("Expected .networkError, got \(error)")
        }
    }

    // MARK: - URL Construction

    func testFetchOrdersBuildsCorrectURL() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "[]")
        let client = makeClient(mock: mock)

        _ = try? await client.fetchOrders(
            accountHash: "myHash",
            maxResults: 10,
            status: .working
        )

        let url = mock.requestsReceived[0].url!
        XCTAssertTrue(url.absoluteString.contains("/accounts/myHash/orders"))
        XCTAssertTrue(url.query?.contains("maxResults=10") ?? false)
        XCTAssertTrue(url.query?.contains("status=WORKING") ?? false)
    }

    func testFetchTransactionsBuildsCorrectURL() async throws {
        let mock = MockURLSession()
        mock.enqueue(statusCode: 200, json: "[]")
        let client = makeClient(mock: mock)

        _ = try? await client.fetchTransactions(
            accountHash: "myHash",
            startDate: "2024-01-01T00:00:00.000Z",
            endDate: "2024-12-31T23:59:59.000Z",
            symbol: "AAPL"
        )

        let url = mock.requestsReceived[0].url!
        XCTAssertTrue(url.absoluteString.contains("/accounts/myHash/transactions"))
        XCTAssertTrue(url.query?.contains("symbol=AAPL") ?? false)
    }
}
