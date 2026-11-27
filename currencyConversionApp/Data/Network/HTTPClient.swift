import Foundation

/// O mínimo que a camada Data precisa para fazer uma requisição HTTP.

protocol HTTPClient {
    func data(from url: URL) async throws -> (Data, URLResponse)
}

/// No app, quem faz a requisição de verdade é o próprio `URLSession`.
/// Não precisamos de uma classe intermediária: basta repassar a chamada.
extension URLSession: HTTPClient {
    func data(from url: URL) async throws -> (Data, URLResponse) {
        try await data(from: url, delegate: nil)
    }
}
