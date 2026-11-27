import SwiftUI

/// A seção "De olho no câmbio": título, "Ver todas" e as moedas acompanhadas.
///
/// O destino de "Ver todas" vem de fora (`seeAllValue`): a seção não sabe
/// qual tela abre, só que existe uma.
struct WatchlistSection<Route: Hashable>: View {
    let state: HomeViewModel.WatchlistState
    let seeAllValue: Route
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("De olho no câmbio")
                    .font(.headline)
                    .foregroundStyle(.textPrimary)
                Spacer()
                NavigationLink("Ver todas", value: seeAllValue)
                    .font(.caption.weight(.medium))
            }

            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            // Linhas de exemplo "apagadas" enquanto carrega.
            ForEach([Currency.usd, .eur]) { currency in
                WatchlistRow(quote: .placeholder(base: currency))
            }
            .redacted(reason: .placeholder)

        case .loaded(let quotes):
            ForEach(quotes) { quote in
                WatchlistRow(quote: quote)
            }

        case .failed:
            HStack {
                Text("Não foi possível carregar as cotações.")
                    .font(.footnote)
                    .foregroundStyle(.textSecondary)
                Spacer()
                Button("Tentar novamente", action: onRetry)
                    .font(.footnote.weight(.medium))
            }
        }
    }
}

/// Uma moeda acompanhada: selo, código, nome, valor e variação do dia.
private struct WatchlistRow: View {
    let quote: CurrencyQuote

    var body: some View {
        HStack(spacing: 12) {
            CurrencyBadge(currency: quote.base)

            VStack(alignment: .leading, spacing: 4) {
                Text(quote.base.code)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                Text(quote.base.name)
                    .font(.caption2)
                    .foregroundStyle(.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(quote.bid, format: .currency(code: quote.target.code).precision(.fractionLength(2)))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.textPrimary)
                change
            }
        }
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }

    /// "↗ 0,32% hoje". Como no Figma, a seta indica a direção e o número vem sem
    /// sinal; a queda é cinza, não vermelha.
    private var change: some View {
        let displayed = quote.percentChange.rounded(toPlaces: 4)
        return HStack(spacing: 3) {
            Image(systemName: displayed > 0 ? "arrow.up.right" : displayed < 0 ? "arrow.down.right" : "minus")
            Text("\(abs(displayed), format: .percent.precision(.fractionLength(2))) hoje")
        }
        .font(.caption2.weight(.medium))
        .monospacedDigit()
        .foregroundStyle(displayed > 0 ? Color.positive : Color.textSecondary)
        .accessibilityLabel(accessibilityChange(displayed))
    }

    private func accessibilityChange(_ value: Decimal) -> String {
        let percent = abs(value).formatted(.percent.precision(.fractionLength(2)))
        if value > 0 { return "Alta de \(percent) hoje" }
        if value < 0 { return "Queda de \(percent) hoje" }
        return "Estável hoje"
    }
}

private extension CurrencyQuote {
    /// Valores de mentira, só para desenhar o esqueleto do carregamento.
    static func placeholder(base: Currency) -> CurrencyQuote {
        CurrencyQuote(base: base, target: .brl, bid: 5.55, percentChange: 0.0012, updatedAt: .now)
    }
}
