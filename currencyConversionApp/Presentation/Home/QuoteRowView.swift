import SwiftUI

/// Uma linha da lista: a moeda de destino, o valor e a variação do dia.
struct QuoteRowView: View {
    let quote: CurrencyQuote

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(quote.target.code)
                    .font(.headline)
                Text(quote.target.name)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                // De 2 a 4 casas: "R$ 5,7465" e também "R$ 0,0371" (JPY → BRL),
                // que com só 2 casas viraria um "R$ 0,04" pouco útil.
                Text(quote.bid, format: .currency(code: quote.target.code).precision(.fractionLength(2...4)))
                    .font(.body.monospacedDigit())
                HStack(spacing: 2) {
                    Image(systemName: changeSymbol)
                    Text(displayedChange, format: .percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)))
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(changeColor)
            }
        }
        // O VoiceOver lê a linha inteira de uma vez, em vez de cada texto separado.
        .accessibilityElement(children: .combine)
    }

    private var displayedChange: Decimal {
        var value = quote.percentChange
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, 4, .plain)
        return rounded
    }

    private var changeSymbol: String {
        if displayedChange > 0 {
            "arrow.up.right"
        } else if displayedChange < 0 {
            "arrow.down.right"
        } else {
            "minus"
        }
    }

    private var changeColor: Color {
        if displayedChange > 0 {
            .green
        } else if displayedChange < 0 {
            .red
        } else {
            .secondary
        }
    }
}

#Preview {
    List {
        QuoteRowView(quote: CurrencyQuote(base: .usd, target: .brl, bid: 5.7465, percentChange: -0.0128, updatedAt: .now))
        QuoteRowView(quote: CurrencyQuote(base: .usd, target: .eur, bid: 0.9116, percentChange: 0.0031, updatedAt: .now))
        QuoteRowView(quote: CurrencyQuote(base: .usd, target: .jpy, bid: 154.32, percentChange: 0, updatedAt: .now))
    }
}
