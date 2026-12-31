import Foundation

/// A taxa usada para converter valores de `from` para `to`.
///
/// Diferente de `CurrencyQuote`, que espelha uma cotação publicada, a taxa
/// pode ter sido calculada (por exemplo, a partir do par inverso).
struct ExchangeRate: Equatable {
    let from: Currency
    let to: Currency
    /// Quanto 1 unidade de `from` vale em `to`.
    let rate: Decimal
    let updatedAt: Date?

    /// A regra da conversão mora no domínio, testável sem tela e sem rede.
    func convert(_ amount: Decimal) -> Decimal {
        amount * rate
    }
}
