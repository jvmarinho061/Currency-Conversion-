import SwiftUI

/// A aparência de cada moeda na tela: cor temática e bandeira.
///
/// Fica na camada de apresentação porque o Domain não conhece SwiftUI.
/// As bandeiras vêm do projeto circle-flags (https://github.com/HatScripts/circle-flags),
/// licença MIT, © HatScripts. A máscara circular dos SVGs foi removida, porque o
/// recorte é feito pela view.
extension Currency {
    /// A cor forte da moeda. Os campos do conversor usam um tom claro dela.
    var themeColor: Color {
        switch self {
        case .brl: .currencyThemeBRL
        case .usd: .currencyThemeUSD
        case .eur: .currencyThemeEUR
        case .gbp: .currencyThemeGBP
        case .jpy: .currencyThemeJPY
        case .cad: .currencyThemeCAD
        case .chf: .currencyThemeCHF
        case .aud: .currencyThemeAUD
        case .cny: .currencyThemeCNY
        case .ars: .currencyThemeARS
        case .btc: .currencyThemeBTC
        default: .textSecondary
        }
    }

    /// A bandeira do país ou bloco da moeda; `nil` para moedas sem bandeira, como o Bitcoin.
    var flag: ImageResource? {
        switch self {
        case .brl: .flagBRL
        case .usd: .flagUSD
        case .eur: .flagEUR
        case .gbp: .flagGBP
        case .jpy: .flagJPY
        case .cad: .flagCAD
        case .chf: .flagCHF
        case .aud: .flagAUD
        case .cny: .flagCNY
        case .ars: .flagARS
        default: nil
        }
    }
}
