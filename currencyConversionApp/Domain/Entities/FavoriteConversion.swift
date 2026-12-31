import Foundation

struct FavoriteConversion: Hashable, Identifiable {
    let pair: CurrencyPair
    let amount: Decimal

    var id: Self { self }
}
