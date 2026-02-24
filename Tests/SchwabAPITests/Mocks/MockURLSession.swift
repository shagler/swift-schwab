import Foundation
@testable import SchwabAPI

final class MockURLSession: URLSessionProtocol {
    private(set) var requestsReceived: [URLRequest] = []
    private var responses: [(Data, URLResponse)] = []
    private var errorToThrow: Error?

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requestsReceived.append(request)
        if let error = errorToThrow {
            throw error
        }
        guard !responses.isEmpty else {
            throw URLError(.badServerResponse)
        }
        return responses.removeFirst()
    }

    // MARK: - Setup helpers

    func enqueue(statusCode: Int, json: String) {
        let data = Data(json.utf8)
        let url = URL(string: "https://api.schwabapi.com")!
        let response = HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
        responses.append((data, response))
    }

    func enqueue(statusCode: Int, data: Data = Data()) {
        let url = URL(string: "https://api.schwabapi.com")!
        let response = HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
        responses.append((data, response))
    }

    func throwError(_ error: Error) {
        errorToThrow = error
    }

    func reset() {
        requestsReceived = []
        responses = []
        errorToThrow = nil
    }
}
