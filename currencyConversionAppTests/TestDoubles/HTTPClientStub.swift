import Foundation
@testable import currencyConversionApp

/// Dublê do `HTTPClient`: responde com JSON fixo conforme o caminho da URL,
/// e registra cada URL pedida.
@MainActor
final class HTTPClientStub: HTTPClient {
    struct Response {
        let statusCode: Int
        let body: String
    }

    /// Respostas indexadas por um trecho do caminho, como "json/available".
    var responses: [String: Response] = [:]
    private(set) var requestedURLs: [URL] = []

    func data(from url: URL) async throws -> (Data, URLResponse) {
        requestedURLs.append(url)
        guard let match = responses.first(where: { url.path().contains($0.key) })?.value else {
            throw URLError(.unsupportedURL)
        }
        let response = HTTPURLResponse(url: url, statusCode: match.statusCode, httpVersion: nil, headerFields: nil)!
        return (Data(match.body.utf8), response)
    }

    func requestCount(containing pathFragment: String) -> Int {
        requestedURLs.filter { $0.path().contains(pathFragment) }.count
    }
}
