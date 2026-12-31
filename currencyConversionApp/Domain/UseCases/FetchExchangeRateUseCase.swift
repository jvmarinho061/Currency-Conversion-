import Foundation

enum ExchangeRateError: Error, Equatable {
    case unavailable
}

struct FetchExchangeRateUseCase {
    private let fetchExchangeRates: FetchExchangeRatesUseCase

    init(repository: any CurrencyQuoteRepository) {
        fetchExchangeRates = FetchExchangeRatesUseCase(repository: repository)
    }

    func execute(from: Currency, to: Currency) async throws -> ExchangeRate {
        let pair = CurrencyPair(base: from, target: to)
        guard let rate = try await fetchExchangeRates.execute(for: [pair])[pair] else {
            throw ExchangeRateError.unavailable
        }
        return rate
    }
}
