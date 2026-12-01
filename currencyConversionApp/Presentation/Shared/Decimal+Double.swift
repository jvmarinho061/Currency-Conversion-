import Foundation

extension Decimal {
    /// O Swift Charts só desenha tipos como `Double`. O domínio continua em
    /// `Decimal`; a conversão acontece só aqui, na hora de desenhar.
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}
