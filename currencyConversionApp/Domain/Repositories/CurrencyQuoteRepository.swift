import Foundation

/// O que o domínio precisa para obter cotações, sem dizer de onde elas vêm.
///
/// O domínio define este protocolo e a camada Data o implementa
/// (Dependency Inversion Principle). Assim, trocar a AwesomeAPI por outra fonte,
/// ou por um dublê em testes e previews, não exige mudar nenhuma regra de negócio.
protocol CurrencyQuoteRepository {
    /// Retorna a cotação mais recente de `base` em cada moeda de `targets`.
    ///
    /// Moedas sem cotação disponível na fonte de dados ficam de fora do resultado.
    func latestQuotes(base: Currency, targets: [Currency]) async throws -> [CurrencyQuote]
}
