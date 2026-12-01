import SwiftUI

/// A bandeira circular da moeda, usada nos campos do conversor.
struct CurrencyFlag: View {
    let currency: Currency
    var size: CGFloat = 36

    var body: some View {
        Group {
            if let flag = currency.flag {
                Image(flag)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(currency == .btc ? "₿" : String(currency.code.prefix(1)))
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(currency.themeColor)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        // Bandeiras com branco na borda (Japão, Suíça...) somem sem um contorno.
        .overlay { Circle().strokeBorder(.cardBorder) }
        .accessibilityHidden(true)  // o seletor ao lado já anuncia a moeda
    }
}

#Preview {
    HStack {
        ForEach(Currency.supported) { CurrencyFlag(currency: $0, size: 28) }
    }
    .padding()
}
