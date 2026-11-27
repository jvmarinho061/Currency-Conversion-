import Foundation

extension Decimal {
    /// Arredonda para `places` casas decimais (meio para cima).
    ///
    /// Útil para decidir cor e seta com a mesma precisão que a tela mostra:
    /// uma variação de -0,003% exibida como "0,00%" não deve aparecer em vermelho.
    func rounded(toPlaces places: Int) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, places, .plain)
        return result
    }
}
