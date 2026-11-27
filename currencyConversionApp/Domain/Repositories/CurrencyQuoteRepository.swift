import Foundation

/// O que o domínio precisa para obter cotações, sem dizer de onde elas vêm.
///
/// O domínio define este protocolo e a camada Data o implementa
/// (Dependency Inversion Principle). Assim, trocar a AwesomeAPI por outra fonte,
/// ou por um dublê em testes e previews, não exige mudar nenhuma regra de negócio.
protocol CurrencyQuoteRepository {
    func latestQuotes(for pairs: [CurrencyPair]) async throws -> [CurrencyQuote]
}

extension CurrencyQuoteRepository {
    func latestQuotes(base: Currency, targets: [Currency]) async throws -> [CurrencyQuote] {
        try await latestQuotes(for: targets.map { CurrencyPair(base: base, target: $0) })
    }
}
