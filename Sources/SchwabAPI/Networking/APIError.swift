
import Foundation

public enum APIError: Error, LocalizedError {
    case notAuthenticated
    case authenticationCancelled
    case networkError(Error)
    case decodingError(Error)
    case httpError(statusCode: Int, body: String?)
    case rateLimitExceeded
    case serverError(statusCode: Int, body: String?)
    case invalidURL

    public var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated. Call authenticate() first."
        case .authenticationCancelled:
            return "Authentication was cancelled by the user."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .httpError(let code, let body):
            return "HTTP error \(code): \(body ?? "no body")"
        case .rateLimitExceeded:
            return "Rate limit exceeded. Please slow down requests."
        case .serverError(let code, let body):
            return "Server error \(code): \(body ?? "no body")"
        case .invalidURL:
            return "Invalid or malformed URL."
        }
    }
}
