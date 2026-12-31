import SwiftUI

struct ConverterCard: View {
    @Binding var amountText: String
    @Binding var fromCurrency: Currency
    @Binding var toCurrency: Currency
    let convertedAmount: String?
    let isLoadingRate: Bool
    let currencies: [Currency]
    let onSwap: () -> Void
    let isFavorite: Bool
    /// Falso quando o valor digitado não pode ser guardado (vazio ou inválido).
    let canFavorite: Bool
    let onToggleFavorite: () -> Void
    var amountFocus: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Conversor de moedas")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                Spacer()
                FavoriteButton(isFavorite: isFavorite, onToggle: onToggleFavorite)
                    .disabled(!canFavorite)
                    // A área de toque tem 44 pt, mas não aumenta a altura da
                    // linha, e a estrela alinha com a borda dos campos.
                    .padding(.vertical, -12)
                    .padding(.trailing, -12)
            }

            label("Você converte")
                .padding(.top, 16)

            CurrencyField(
                currency: $fromCurrency,
                currencies: currencies,
                symbolColor: .textSecondary
            ) {
                TextField("0,00", text: $amountText)
                    #if os(iOS)
                    .keyboardType(.decimalPad)
                    #endif
                    .focused(amountFocus)
                    .foregroundStyle(.textPrimary)
                    .accessibilityLabel("Valor a converter")
            }
            .padding(.top, 8)

            swapRow
                .padding(.vertical, 14)

            label("Você recebe")

            CurrencyField(
                currency: $toCurrency,
                currencies: currencies,
                symbolColor: .positive
            ) {
                Text(convertedAmount ?? "0.000,00")
                    .foregroundStyle(.positive)
                    // Enquanto a taxa carrega, mostra um "esqueleto" no lugar do número.
                    .redacted(reason: isLoadingRate ? .placeholder : [])
                    .contentTransition(.numericText())
                    .accessibilityLabel("Valor convertido")
            }
            .padding(.top, 8)
        }
        .padding(20)
        .padding(.bottom, 20)
        .cardStyle(cornerRadius: 24)
    }

    private func label(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(.textSecondary)
    }

    /// A linha divisória com o botão de inverter no meio.
    private var swapRow: some View {
        ZStack {
            Rectangle()
                .fill(.cardBorder)
                .frame(height: 1)
            Button(action: onSwap) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.cardBackground)
                    .padding(.horizontal, 2)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(.brand)
            .accessibilityLabel("Inverter moedas")
        }
    }
}

private struct CurrencyField<Value: View>: View {
    @Binding var currency: Currency
    let currencies: [Currency]
    let symbolColor: Color
    @ViewBuilder let value: Value

    var body: some View {
        HStack(spacing: 12) {
            CurrencyFlag(currency: currency)
            VStack(alignment: .leading, spacing: 6) {
                Text(currencySymbol)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(symbolColor)
                value
                    .font(.title.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
            CurrencyMenu(currency: $currency, currencies: currencies)
        }
        .padding(14)
        .background {
            let shape = RoundedRectangle(cornerRadius: 14)
            shape
                .fill(currency.themeColor.opacity(0.12))
                .overlay { shape.strokeBorder(currency.themeColor.opacity(0.25)) }
                .animation(.easeInOut(duration: 0.25), value: currency)
        }
    }

    /// "US$", "R$", "€"... no formato do idioma do aparelho.
    private var currencySymbol: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.code
        return formatter.currencySymbol
    }
}

/// A pílula "USD ⌄" que abre a lista de moedas.
private struct CurrencyMenu: View {
    @Binding var currency: Currency
    let currencies: [Currency]

    var body: some View {
        Menu {
            Picker("Moeda", selection: $currency) {
                ForEach(currencies) { currency in
                    Label {
                        Text("\(currency.code) · \(currency.name)")
                    } icon: {
                        if let flag = currency.flag {
                            Image(flag)
                        } else {
                            Image(systemName: "bitcoinsign.circle")
                        }
                    }
                    .tag(currency)
                }
            }
        } label: {
            HStack {
                Text(currency.code)
                    .font(.footnote.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.textPrimary)
            .padding(.horizontal, 13)
            .frame(width: 90, height: 36)
            .background(.cardBackground, in: .capsule)
        }
        .accessibilityLabel("Moeda: \(currency.name)")
    }
}

#Preview {
    @Previewable @State var amount = "1.000,00"
    @Previewable @State var from = Currency.usd
    @Previewable @State var to = Currency.brl
    @Previewable @State var isFavorite = false
    @Previewable @FocusState var focused: Bool

    ConverterCard(
        amountText: $amount,
        fromCurrency: $from,
        toCurrency: $to,
        convertedAmount: "5.240,00",
        isLoadingRate: false,
        currencies: Currency.supported,
        onSwap: { (from, to) = (to, from) },
        isFavorite: isFavorite,
        canFavorite: true,
        onToggleFavorite: { isFavorite.toggle() },
        amountFocus: $focused
    )
    .padding()
    .background(.appBackground)
}
