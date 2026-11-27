import SwiftUI

/// O círculo com o símbolo da moeda, usado em "De olho no câmbio".
///
/// As cores de USD e EUR vêm do Figma; as demais usam um estilo neutro
/// até o design defini-las.
struct CurrencyBadge: View {
    let currency: Currency

    var body: some View {
        Text(symbol)
            .font(.title3.weight(.semibold))
            .foregroundStyle(style.foreground)
            .frame(width: 40, height: 40)
            .background(style.background, in: .circle)
            .accessibilityHidden(true)  // o código e o nome ao lado já dizem qual é a moeda
    }

    private var symbol: String {
        switch currency {
        case .usd, .cad, .aud, .ars: "$"
        case .eur: "€"
        case .gbp: "£"
        case .jpy, .cny: "¥"
        case .brl: "R$"
        case .btc: "₿"
        default: String(currency.code.prefix(1))
        }
    }

    private var style: (foreground: Color, background: Color) {
        switch currency {
        case .usd: (.brand, .badgeUSDBackground)
        case .eur: (.badgeEURForeground, .badgeEURBackground)
        default: (.textPrimary, .fieldBackground)
        }
    }
}

#Preview {
    HStack {
        CurrencyBadge(currency: .usd)
        CurrencyBadge(currency: .eur)
        CurrencyBadge(currency: .gbp)
    }
    .padding()
}
