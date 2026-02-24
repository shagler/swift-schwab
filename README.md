# swift-schwab

A Swift wrapper for the [Charles Schwab Individual Trader API](https://developer.schwab.com).

## Requirements

- iOS 13+ / macOS 10.15+
- Swift 5.10+

## Installation

Add the package via Xcode:

1. From the **File** menu, select **Add Package Dependencies**
2. Enter `https://github.com/shagler/swift-schwab` as the repository URL
3. Link **SchwabAPI** to your app target

Or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/shagler/swift-schwab", from: "1.0.0")
]
```

## Setup

Register your app at [developer.schwab.com](https://developer.schwab.com) to obtain a Client ID, Client Secret, and Callback URL.

## Usage

### Authentication

Schwab uses OAuth2 authorization code flow. The library handles this automatically via `ASWebAuthenticationSession`.

```swift
import SchwabAPI

let schwab = SchwabAPI(
    clientId: "your_client_id",
    clientSecret: "your_client_secret",
    redirectURI: "your-app://oauth/callback"
)

// Call from your UIViewController (iOS) or NSWindowController (macOS)
try await schwab.authenticate(presentationContextProvider: self)
```

### Fetching Accounts

Account numbers must be resolved to their hash values before use:

```swift
// Get account number → hash mappings
let accountNumbers = try await schwab.fetchAccountNumbers()
let accountHash = accountNumbers[0].hashValue

// Fetch account summary
let account = try await schwab.fetchAccount(accountHash: accountHash)
print(account.currentBalances?.liquidationValue ?? 0)

// Fetch all accounts with positions
let accounts = try await schwab.fetchAccounts(includePositions: true)
for account in accounts {
    for position in account.positions ?? [] {
        print("\(position.instrument.symbol): \(position.marketValue)")
    }
}
```

### Orders

```swift
// Fetch open orders
let orders = try await schwab.fetchOrders(
    accountHash: accountHash,
    status: .working
)

// Place a limit order
let order = OrderRequest(
    orderType: .limit,
    session: .normal,
    duration: .day,
    price: 150.00,
    orderLegCollection: [
        OrderLegRequest(
            instruction: .buy,
            quantity: 10,
            instrument: InstrumentRequest(symbol: "AAPL", assetType: .equity)
        )
    ]
)
try await schwab.placeOrder(order, accountHash: accountHash)

// Cancel an order
try await schwab.cancelOrder(orderId: 12345, accountHash: accountHash)
```

### Market Data

```swift
let quotes = try await schwab.fetchQuotes(symbols: ["AAPL", "MSFT", "GOOGL"])
if let aapl = quotes["AAPL"] {
    print("AAPL last: \(aapl.quote?.lastPrice ?? 0)")
}
```

### Transactions

```swift
let transactions = try await schwab.fetchTransactions(
    accountHash: accountHash,
    startDate: "2024-01-01T00:00:00.000Z",
    endDate: "2024-12-31T23:59:59.000Z",
    types: "TRADE"
)
```

### Error Handling

```swift
do {
    let accounts = try await schwab.fetchAccounts()
} catch APIError.notAuthenticated {
    // Call authenticate() first
} catch APIError.rateLimitExceeded {
    // Back off and retry
} catch APIError.httpError(let statusCode, let body) {
    print("HTTP \(statusCode): \(body ?? "")")
} catch APIError.networkError(let error) {
    print("Network: \(error.localizedDescription)")
}
```

### Token Refresh

Access tokens expire after 30 minutes. The library automatically refreshes them before expiry. You can also trigger a refresh manually:

```swift
try await schwab.refreshTokens()
```
