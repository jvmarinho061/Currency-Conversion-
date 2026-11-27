import Foundation

/// Busca as cotações de uma moeda de referência contra as demais moedas do app.
struct FetchQuotesUseCase {
    private let repository: any CurrencyQuoteRepository

    init(repository: any CurrencyQuoteRepository) {
        self.repository = repository
    }

    func execute(base: Currency) async throws -> [CurrencyQuote] {
        let targets = Currency.supported.filter { $0 != base }
        let quotes = try await repository.latestQuotes(base: base, targets: targets)
        return quotes.sorted { position(of: $0.target) < position(of: $1.target) }
    }

    private func position(of currency: Currency) -> Int {
        Currency.supported.firstIndex(of: currency) ?? .max
    }
}
