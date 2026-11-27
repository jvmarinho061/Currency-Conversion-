import Foundation

enum ExchangeRateError: Error, Equatable {
    case unavailable
}

struct FetchExchangeRateUseCase {
    private let repository: any CurrencyQuoteRepository

    init(repository: any CurrencyQuoteRepository) {
        self.repository = repository
    }

    func execute(from: Currency, to: Currency) async throws -> ExchangeRate {
        guard from != to else {
            return ExchangeRate(from: from, to: to, rate: 1, updatedAt: .now)
        }

        // Os dois sentidos numa única requisição.
        let direct = CurrencyPair(base: from, target: to)
        let quotes = try await repository.latestQuotes(for: [direct, direct.reversed])

        if let quote = quotes.first(where: { $0.base == from && $0.target == to }) {
            return ExchangeRate(from: from, to: to, rate: quote.bid, updatedAt: quote.updatedAt)
        }
        if let inverse = quotes.first(where: { $0.base == to && $0.target == from }), inverse.bid != 0 {
            return ExchangeRate(from: from, to: to, rate: 1 / inverse.bid, updatedAt: inverse.updatedAt)
        }
        throw ExchangeRateError.unavailable
    }
}
