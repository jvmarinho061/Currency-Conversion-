import Foundation

/// A cotação de uma moeda (`base`) em outra (`target`).
/// Só tem os campos que o app usa hoje. Outros dados que a API oferece
/// (máxima, mínima, venda...) entram quando alguma tela precisar deles.
struct CurrencyQuote: Identifiable, Equatable {
    let base: Currency
    let target: Currency
    let bid: Decimal
    let percentChange: Decimal
    let updatedAt: Date

    var id: String { "\(base.code)-\(target.code)" }
}
