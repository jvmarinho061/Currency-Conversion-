import Charts
import SwiftUI

/// O card "Variação diária": a variação do último fechamento em destaque e
/// uma barra por dia, verde para alta e azul para queda.
///
/// Com `changes` vazio, mostra o carregamento no lugar do gráfico.
struct DailyChangeCard: View {
    let from: Currency
    let to: Currency
    let changes: [RateChange]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Variação diária")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                Spacer()
                Text("\(from.code) / \(to.code)")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.chartLabel)
            }

            Text(latestChange, format: .percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)))
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color(for: latestChange))
                .contentTransition(.numericText())
                .padding(.top, 4)

            Text(latestDayText)
                .font(.caption2)
                .foregroundStyle(.chartLabel)
                .padding(.top, 2)

            Group {
                if changes.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    chart
                }
            }
            .frame(height: 110)
            .padding(.top, 14)
        }
        .redacted(reason: changes.isEmpty ? .placeholder : [])
        .padding(17)
        .cardStyle(cornerRadius: 20)
    }

    // MARK: - Textos

    /// A variação na precisão exibida: decide cor e sinal sem mostrar "-0,00%" em azul.
    private var latestChange: Decimal {
        changes.last?.change.rounded(toPlaces: 4) ?? 0
    }

    /// "hoje em relação ao dia anterior", ou a data do último fechamento
    /// (nos fins de semana e feriados não há cotação do dia).
    private var latestDayText: String {
        guard let date = changes.last?.date, !Calendar.current.isDateInToday(date) else {
            return "hoje em relação ao dia anterior"
        }
        return "em \(date.formatted(.dateTime.day().month(.abbreviated))), em relação ao dia anterior"
    }

    private func color(for change: Decimal) -> Color {
        change < 0 ? .brand : .positive
    }

    // MARK: - Gráfico

    private var chart: some View {
        Chart {
            ForEach(Array(changes.enumerated()), id: \.offset) { index, item in
                let change = item.change.rounded(toPlaces: 4)
                BarMark(
                    x: .value("Dia", index),
                    y: .value("Variação", change.doubleValue),
                    width: .fixed(16)
                )
                .cornerRadius(3)
                .foregroundStyle(color(for: change))
                // Como no Figma: o dia mais recente em cor cheia, os anteriores mais claros.
                .opacity(index == changes.count - 1 ? 1 : 0.62)
                .accessibilityLabel(item.date.formatted(.dateTime.weekday(.wide).day().month()))
                .accessibilityValue(change.formatted(.percent.precision(.fractionLength(2))))
            }
        }
        .chartXScale(domain: -0.6...(Double(changes.count) - 0.4))
        .chartYScale(domain: -yBound...yBound)
        .chartXAxis {
            AxisMarks(values: Array(changes.indices)) { value in
                if let index = value.as(Int.self) {
                    let isLatest = index == changes.count - 1
                    AxisValueLabel {
                        Text(changes[index].date.formatted(.dateTime.weekday(.narrow)))
                    }
                    .font(.caption2.weight(isLatest ? .semibold : .regular))
                    .foregroundStyle(isLatest ? Color.positive : Color.chartLabel)
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: [yBound, 0, -yBound]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                    .foregroundStyle(Color.cardBorder)
                AxisValueLabel {
                    if let change = value.as(Double.self) {
                        Text(change, format: .percent.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))
                    }
                }
                .font(.caption2)
                .foregroundStyle(Color.chartLabel)
            }
        }
    }

    /// Limite simétrico do eixo: a maior variação arredondada para cima ao
    /// próximo 0,1% (0,56% vira ±0,6%, como no Figma).
    private var yBound: Double {
        let largest = changes.map { abs($0.change.doubleValue) }.max() ?? 0
        return max((largest * 1000).rounded(.up) / 1000, 0.001)
    }
}

#if DEBUG
#Preview {
    let values: [Decimal] = [0.0027, 0.0029, -0.0023, 0.0056, -0.0015, 0.0037, 0.0032]

    DailyChangeCard(
        from: .usd,
        to: .brl,
        changes: values.enumerated().map { index, change in
            RateChange(date: Calendar.current.date(byAdding: .day, value: index - 6, to: .now)!, change: change)
        }
    )
    .padding()
    .background(.appBackground)
}
#endif
