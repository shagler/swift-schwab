
import Foundation
import AuthenticationServices

final class OAuthManager: NSObject {
    private let clientId: String
    private let clientSecret: String
    private let redirectURI: String

    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry: Date?

    private var basicAuthHeader: String {
        let raw = "\(clientId):\(clientSecret)"
        return "Basic \(Data(raw.utf8).base64EncodedString())"
    }

    var isAuthenticated: Bool {
        accessToken != nil
    }

    init(clientId: String, clientSecret: String, redirectURI: String) {
        self.clientId = clientId
        self.clientSecret = clientSecret
        self.redirectURI = redirectURI
    }

    // For testing: inject a known token without going through OAuth
    func setTokensForTesting(accessToken: String, expiresIn: TimeInterval = 1800) {
        self.accessToken = accessToken
        self.tokenExpiry = Date().addingTimeInterval(expiresIn)
    }

    /// Returns a valid access token, refreshing proactively if within 60 seconds of expiry.
    func validAccessToken() async throws -> String {
        if let expiry = tokenExpiry, Date() >= expiry.addingTimeInterval(-60) {
            try await performRefresh()
        }
        guard let token = accessToken else {
            throw APIError.notAuthenticated
        }
        return token
    }

    /// Launches ASWebAuthenticationSession to complete the OAuth2 authorization_code flow.
    @MainActor
    func authenticate(
        presentationContextProvider: ASWebAuthenticationPresentationContextProviding
    ) async throws {
        var components = URLComponents(string: "https://api.schwabapi.com/v1/oauth/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
        ]
        guard let authURL = components.url else { throw APIError.invalidURL }
        let scheme = URL(string: redirectURI)?.scheme ?? "schwab"

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: scheme
            ) { url, error in
                if let error = error as? ASWebAuthenticationSessionError,
                   error.code == .canceledLogin {
                    continuation.resume(throwing: APIError.authenticationCancelled)
                } else if let error = error {
                    continuation.resume(throwing: APIError.networkError(error))
                } else if let url = url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: APIError.invalidURL)
                }
            }
            session.presentationContextProvider = presentationContextProvider
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }

        guard let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value
        else {
            throw APIError.invalidURL
        }

        try await exchangeCode(code)
    }

    /// Manually triggers a token refresh using the stored refresh token.
    func refreshTokens() async throws {
        try await performRefresh()
    }

    // MARK: - Private

    private func exchangeCode(_ code: String) async throws {
        guard let encodedRedirect = redirectURI.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedCode = code.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        else {
            throw APIError.invalidURL
        }
        let body = "grant_type=authorization_code&code=\(encodedCode)&redirect_uri=\(encodedRedirect)"
        try await postToken(body: body)
    }

    private func performRefresh() async throws {
        guard let token = refreshToken else { throw APIError.notAuthenticated }
        guard let encodedToken = token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        else { throw APIError.invalidURL }
        let body = "grant_type=refresh_token&refresh_token=\(encodedToken)"
        try await postToken(body: body)
    }

    private func postToken(body: String) async throws {
        guard let url = URL(string: "https://api.schwabapi.com/v1/oauth/token") else {
            throw APIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(basicAuthHeader, forHTTPHeaderField: "Authorization")
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(statusCode) else {
            throw APIError.httpError(statusCode: statusCode, body: String(data: data, encoding: .utf8))
        }

        let decoded: OAuthTokenResponse
        do {
            decoded = try JSONDecoder().decode(OAuthTokenResponse.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
        self.accessToken = decoded.accessToken
        self.refreshToken = decoded.refreshToken ?? self.refreshToken
        self.tokenExpiry = Date().addingTimeInterval(TimeInterval(decoded.expiresIn))
    }
}

// MARK: - Private response type

private struct OAuthTokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }
}
