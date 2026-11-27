import Foundation

/// Um par de moedas: quanto 1 unidade de `base` vale em `target`.
struct CurrencyPair: Hashable {
    let base: Currency
    let target: Currency

    /// O mesmo par no sentido contrário (USD→BRL vira BRL→USD).
    var reversed: CurrencyPair {
        CurrencyPair(base: target, target: base)
    }
}
