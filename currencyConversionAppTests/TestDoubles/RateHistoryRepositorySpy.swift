import Foundation
@testable import currencyConversionApp

/// Dublê do repositório de histórico: responde por par e registra cada pedido.
///
/// Um par sem resposta cadastrada devolve vazio, como a AwesomeAPI faz com
/// um par que não existe.
@MainActor
final class RateHistoryRepositorySpy: RateHistoryRepository {
    // Tipos aninhados não herdam o `@MainActor` da classe; sem a anotação, o
    // `==` gerado usaria fora do MainActor o `Equatable` de `CurrencyPair`.
    @MainActor
    struct Request: Equatable {
        let pair: CurrencyPair
        let count: Int
    }

    var pointsByPair: [CurrencyPair: [RatePoint]] = [:]
    var error: (any Error)?
    private(set) var requests: [Request] = []

    func dailyRates(for pair: CurrencyPair, count: Int) async throws -> [RatePoint] {
        requests.append(Request(pair: pair, count: count))
        if let error { throw error }
        return pointsByPair[pair] ?? []
    }
}

extension RatePoint {
    /// Um ponto no dia `day` (contado a partir de 1970), para os testes.
    static func fixture(day: Int, rate: Decimal) -> RatePoint {
        RatePoint(date: Date(timeIntervalSince1970: Double(day) * 86_400), rate: rate)
    }
}
