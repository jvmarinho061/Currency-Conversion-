import Foundation

struct FetchWatchlistUseCase {
    private let repository: any CurrencyQuoteRepository
    private let currencies: [Currency]
    private let target: Currency

    init(repository: any CurrencyQuoteRepository, currencies: [Currency] = [.usd, .eur], target: Currency = .brl) {
        self.repository = repository
        self.currencies = currencies
        self.target = target
    }

    func execute() async throws -> [CurrencyQuote] {
        let pairs = currencies
            .filter { $0 != target }
            .map { CurrencyPair(base: $0, target: target) }
        let quotes = try await repository.latestQuotes(for: pairs)
        return quotes.sorted { position(of: $0.base) < position(of: $1.base) }
    }

    private func position(of currency: Currency) -> Int {
        currencies.firstIndex(of: currency) ?? .max
    }
}
