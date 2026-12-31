import Foundation

struct FetchExchangeRatesUseCase {
    private let repository: any CurrencyQuoteRepository

    init(repository: any CurrencyQuoteRepository) {
        self.repository = repository
    }

    func execute(for pairs: [CurrencyPair]) async throws -> [CurrencyPair: ExchangeRate] {
        let requestedPairs = pairsToRequest(for: pairs)
        let quotes = requestedPairs.isEmpty ? [] : try await repository.latestQuotes(for: requestedPairs)
        let quotesByPair = Dictionary(
            quotes.map { (CurrencyPair(base: $0.base, target: $0.target), $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var rates: [CurrencyPair: ExchangeRate] = [:]
        for pair in pairs {
            rates[pair] = rate(for: pair, in: quotesByPair)
        }
        return rates
    }

    /// Os dois sentidos de cada par, sem repetição. Moedas iguais não precisam de cotação.
    private func pairsToRequest(for pairs: [CurrencyPair]) -> [CurrencyPair] {
        var seen: Set<CurrencyPair> = []
        return pairs
            .filter { $0.base != $0.target }
            .flatMap { [$0, $0.reversed] }
            .filter { seen.insert($0).inserted }
    }

    private func rate(for pair: CurrencyPair, in quotes: [CurrencyPair: CurrencyQuote]) -> ExchangeRate? {
        if pair.base == pair.target {
            return ExchangeRate(from: pair.base, to: pair.target, rate: 1, updatedAt: nil)
        }
        if let quote = quotes[pair] {
            return ExchangeRate(from: pair.base, to: pair.target, rate: quote.bid, updatedAt: quote.updatedAt)
        }
        if let inverse = quotes[pair.reversed], inverse.bid != 0 {
            return ExchangeRate(from: pair.base, to: pair.target, rate: 1 / inverse.bid, updatedAt: inverse.updatedAt)
        }
        return nil
    }
}
