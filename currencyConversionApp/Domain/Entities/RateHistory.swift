import Foundation
struct RateHistory: Equatable {
    let from: Currency
    let to: Currency
    let closes: [RatePoint]

    var latest: RatePoint? {
        closes.last
    }
    func points(last count: Int) -> [RatePoint] {
        Array(closes.suffix(count))
    }

    func change(overLast count: Int) -> Decimal? {
        let window = points(last: count)
        guard window.count >= 2, let first = window.first, let last = window.last, first.rate != 0 else {
            return nil
        }
        return last.rate / first.rate - 1
    }

    var dailyChanges: [RateChange] {
        zip(closes, closes.dropFirst()).compactMap { previous, current in
            guard previous.rate != 0 else { return nil }
            return RateChange(date: current.date, change: current.rate / previous.rate - 1)
        }
    }
}
