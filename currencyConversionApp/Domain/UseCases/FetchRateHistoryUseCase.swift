import Foundation

struct FetchRateHistoryUseCase {
    private let repository: any RateHistoryRepository

    init(repository: any RateHistoryRepository) {
        self.repository = repository
    }
    func execute(from: Currency, to: Currency, closes count: Int) async throws -> RateHistory {
        guard from != to else { throw ExchangeRateError.unavailable }

        let pair = CurrencyPair(base: from, target: to)
        var points = try await repository.dailyRates(for: pair, count: count)

        if points.isEmpty {
            points = try await repository.dailyRates(for: pair.reversed, count: count)
                .compactMap { point in
                    point.rate == 0 ? nil : RatePoint(date: point.date, rate: 1 / point.rate)
                }
        }

        guard points.count >= 2 else { throw ExchangeRateError.unavailable }
        return RateHistory(from: from, to: to, closes: points)
    }
}
