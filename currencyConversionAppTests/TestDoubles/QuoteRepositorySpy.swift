import Foundation
@testable import currencyConversionApp

/// Dublê do repositório: devolve um resultado pré-definido e guarda os
/// argumentos que recebeu, para o teste conferir o que foi pedido.
///
/// É a injeção de dependência pagando a conta: o caso de uso e o ViewModel
/// são testados sem rede, sem AwesomeAPI e sem esperar nada.
@MainActor
final class QuoteRepositorySpy: CurrencyQuoteRepository {
    var result: Result<[CurrencyQuote], any Error> = .success([])
    private(set) var receivedBase: Currency?
    private(set) var receivedTargets: [Currency] = []

    func latestQuotes(base: Currency, targets: [Currency]) async throws -> [CurrencyQuote] {
        receivedBase = base
        receivedTargets = targets
        return try result.get()
    }
}

extension CurrencyQuote {
    /// Cria uma cotação qualquer para os testes que só se importam com as moedas.
    static func fixture(base: Currency = .usd, target: Currency, bid: Decimal = 1) -> CurrencyQuote {
        CurrencyQuote(base: base, target: target, bid: bid, percentChange: 0, updatedAt: Date(timeIntervalSince1970: 0))
    }
}
