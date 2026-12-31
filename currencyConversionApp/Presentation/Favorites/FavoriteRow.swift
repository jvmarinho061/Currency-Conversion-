import SwiftUI

/// Uma favorita na lista: o par e o valor guardado à esquerda, o valor
/// convertido e a taxa atual à direita.
struct FavoriteRow: View {
    let favorite: FavoriteConversion
    let rateState: HomeViewModel.RateState

    private var from: Currency { favorite.pair.base }
    private var to: Currency { favorite.pair.target }

    var body: some View {
        HStack(spacing: 12) {
            flags

            VStack(alignment: .leading, spacing: 4) {
                Text("\(from.code) → \(to.code)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                    .accessibilityLabel("\(from.name) para \(to.name)")
                Text(favorite.amount, format: .currency(code: from.code).precision(.fractionLength(2)))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.textSecondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                conversion
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }

    /// As duas bandeiras sobrepostas, com a moeda de origem na frente.
    private var flags: some View {
        HStack(spacing: -10) {
            CurrencyFlag(currency: from, size: 32)
                .zIndex(1)
            CurrencyFlag(currency: to, size: 32)
        }
    }

    @ViewBuilder
    private var conversion: some View {
        switch rateState {
        case .loading:
            // Um valor de mentira, só para desenhar o esqueleto do carregamento.
            conversionTexts(for: ExchangeRate(from: from, to: to, rate: 1, updatedAt: nil))
                .redacted(reason: .placeholder)

        case .loaded(let rate):
            conversionTexts(for: rate)

        case .unavailable:
            message("Sem cotação")

        case .failed:
            message("Cotação indisponível")
        }
    }

    @ViewBuilder
    private func conversionTexts(for rate: ExchangeRate) -> some View {
        Text(rate.convert(favorite.amount), format: .currency(code: to.code).precision(.fractionLength(2)))
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.positive)
        Text("1 \(from.code) = \(rate.rate, format: .currency(code: to.code).precision(.fractionLength(2...4)))")
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.textSecondary)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.textSecondary)
    }
}

#Preview {
    let favorite = FavoriteConversion(pair: CurrencyPair(base: .usd, target: .brl), amount: 1000)
    List {
        FavoriteRow(
            favorite: favorite,
            rateState: .loaded(ExchangeRate(from: .usd, to: .brl, rate: 5.24, updatedAt: .now))
        )
        FavoriteRow(favorite: favorite, rateState: .loading)
        FavoriteRow(favorite: favorite, rateState: .unavailable)
        FavoriteRow(favorite: favorite, rateState: .failed)
    }
}
