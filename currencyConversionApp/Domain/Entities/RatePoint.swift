import Foundation

struct RatePoint: Equatable {
    let date: Date
    let rate: Decimal
}

struct RateChange: Equatable {
    let date: Date
    let change: Decimal
}
