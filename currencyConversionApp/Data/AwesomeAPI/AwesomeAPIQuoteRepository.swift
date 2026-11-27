import Foundation

/// Detalhe importante da API: se um dos pares pedidos em `/json/last` não
/// existir, a requisição inteira falha com 404. Por isso, antes de cotar,
/// consultamos a lista de pares disponíveis e pedimos só os que existem.
/// Essa é uma limitação desta fonte de dados, não uma regra de negócio,
/// então fica aqui e não no domínio.
final class AwesomeAPIQuoteRepository: CurrencyQuoteRepository {
    private let httpClient: any HTTPClient
    private let decoder = JSONDecoder()

    private var availablePairs: Set<String>?

    init(httpClient: any HTTPClient) {
        self.httpClient = httpClient
    }

    func latestQuotes(base: Currency, targets: [Currency]) async throws -> [CurrencyQuote] {
        let available = try await loadAvailablePairs()
        let quotableTargets = targets.filter { available.contains(Self.pair(base, $0)) }
        guard !quotableTargets.isEmpty else { return [] }

        let pairs = quotableTargets.map { Self.pair(base, $0) }
        let response: [String: QuoteDTO] = try await get(.latestQuotes(pairs: pairs))

        let targetsByCode = Dictionary(uniqueKeysWithValues: quotableTargets.map { ($0.code, $0) })
        return try response.values.compactMap { dto in
            guard let target = targetsByCode[dto.codein] else { return nil }
            return try dto.toDomain(base: base, target: target)
        }
    }

    // MARK: - Privado

    private func loadAvailablePairs() async throws -> Set<String> {
        if let availablePairs {
            return availablePairs
        }
        let response: [String: String] = try await get(.availablePairs)
        let pairs = Set(response.keys)
        availablePairs = pairs
        return pairs
    }
    private func get<Response: Decodable>(_ endpoint: AwesomeAPIEndpoint) async throws -> Response {
        let (data, response) = try await httpClient.data(from: endpoint.url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NetworkError.httpStatus(httpResponse.statusCode)
        }
        return try decoder.decode(Response.self, from: data)
    }

    private static func pair(_ base: Currency, _ target: Currency) -> String {
        "\(base.code)-\(target.code)"
    }
}
