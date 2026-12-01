import Foundation

/// Detalhe importante da API: se um dos pares pedidos em `/json/last` não
/// existir, a requisição inteira falha com 404. Por isso, antes de cotar,
/// consultamos a lista de pares disponíveis e pedimos só os que existem.
/// Essa é uma limitação desta fonte de dados, não uma regra de negócio,
/// então fica aqui e não no domínio.
///
/// É o adaptador da AwesomeAPI para dois contratos do domínio, cotações e
/// histórico, que assim compartilham o cache da lista de pares.
final class AwesomeAPIQuoteRepository: CurrencyQuoteRepository, RateHistoryRepository {
    private let httpClient: any HTTPClient
    private let decoder = JSONDecoder()

    /// Pares que a API conhece, como "USD-BRL". A lista quase não muda, então é
    /// baixada uma vez por sessão. Guardamos a *tarefa*, e não só o resultado:
    /// se duas telas pedirem ao mesmo tempo, a segunda espera a mesma requisição.
    private var availablePairsTask: Task<Set<String>, any Error>?

    init(httpClient: any HTTPClient) {
        self.httpClient = httpClient
    }

    func latestQuotes(for pairs: [CurrencyPair]) async throws -> [CurrencyQuote] {
        let available = try await loadAvailablePairs()
        let quotablePairs = pairs.filter { available.contains(Self.key(for: $0)) }
        guard !quotablePairs.isEmpty else { return [] }

        let response: [String: QuoteDTO] = try await get(.latestQuotes(pairs: quotablePairs.map(Self.key(for:))))

        // Casa cada cotação recebida com o par pedido, pelos dois códigos.
        let pairsByKey = Dictionary(quotablePairs.map { (Self.key(for: $0), $0) }, uniquingKeysWith: { first, _ in first })
        return try response.values.compactMap { dto in
            guard let pair = pairsByKey["\(dto.code)-\(dto.codein)"] else { return nil }
            return try dto.toDomain(base: pair.base, target: pair.target)
        }
    }

    func dailyRates(for pair: CurrencyPair, count: Int) async throws -> [RatePoint] {
        let key = Self.key(for: pair)
        guard try await loadAvailablePairs().contains(key) else { return [] }
        let response: [DailyQuoteDTO] = try await get(.daily(pair: key, count: count))
        return try response
            .map { try $0.toDomain() }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Privado

    private func loadAvailablePairs() async throws -> Set<String> {
        if let availablePairsTask {
            return try await availablePairsTask.value
        }
        let task = Task {
            let response: [String: String] = try await get(.availablePairs)
            return Set(response.keys)
        }
        availablePairsTask = task
        do {
            return try await task.value
        } catch {
            availablePairsTask = nil
            throw error
        }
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

    /// O formato de par usado pela AwesomeAPI: "USD-BRL".
    private static func key(for pair: CurrencyPair) -> String {
        "\(pair.base.code)-\(pair.target.code)"
    }
}
