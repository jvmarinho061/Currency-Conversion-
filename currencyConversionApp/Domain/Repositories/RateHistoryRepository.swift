import Foundation

protocol RateHistoryRepository {
    func dailyRates(for pair: CurrencyPair, count: Int) async throws -> [RatePoint]
}
