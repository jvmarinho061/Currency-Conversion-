import Charts
import SwiftUI

/// O card "Cotação • USD / BRL": valor atual, variação no período e a linha
/// suavizada da cotação, com o seletor de período.
///
/// Com `points` vazio, mostra o carregamento no lugar do gráfico, mas mantém
/// o cabeçalho (e o seletor de período) na tela.
struct RateEvolutionCard: View {
    let from: Currency
    let to: Currency
    let points: [RatePoint]
    let periodChange: Decimal?
    @Binding var period: HomeViewModel.HistoryPeriod

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Cotação • \(from.code) / \(to.code)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                Spacer()
                periodMenu
            }

            Text(latestRateText)
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.textPrimary)
                .contentTransition(.numericText())
                .padding(.top, 4)

            changeText
                .padding(.top, 2)

            Group {
                if points.count >= 2 {
                    chart
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(height: 110)
            .padding(.top, 14)
        }
        .redacted(reason: points.isEmpty ? .placeholder : [])
        .padding(17)
        .cardStyle(cornerRadius: 20)
    }

    // MARK: - Cabeçalho

    /// O selo "7 dias" do Figma, que aqui abre a lista de períodos.
    private var periodMenu: some View {
        Menu {
            Picker("Período", selection: $period) {
                ForEach(HomeViewModel.HistoryPeriod.allCases) { period in
                    Text(period.label).tag(period)
                }
            }
        } label: {
            HStack(spacing: 3) {
                Text(period.label)
                Image(systemName: "chevron.down")
                    .imageScale(.small)
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(.positive)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(.fieldPositiveBackground, in: .capsule)
        }
        .unredacted()
        .accessibilityLabel("Período: \(period.label)")
    }

    private var latestRateText: String {
        let rate = points.last?.rate ?? 0
        return rate.formatted(.currency(code: to.code).precision(.fractionLength(2...4)))
    }

    /// "+1,16% em 7 dias". A cor segue a regra da Home: alta em verde, queda em cinza.
    private var changeText: some View {
        let change = periodChange?.rounded(toPlaces: 4) ?? 0
        return Text("\(change, format: .percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false))) em \(period.rawValue) dias")
            .font(.caption2.weight(.medium))
            .foregroundStyle(change > 0 ? Color.positive : Color.textSecondary)
    }

    // MARK: - Gráfico

    private var chart: some View {
        Chart {
            ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                // A área e a linha usam a mesma curva, para a área acompanhar a linha.
                AreaMark(
                    x: .value("Dia", index),
                    yStart: .value("Base", yDomain.lowerBound),
                    yEnd: .value("Cotação", point.rate.doubleValue)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(Color.positive.opacity(0.08))

                // `.monotone` arredonda a linha sem nunca passar do maior ou do
                // menor valor real: suave, mas sem inventar picos.
                LineMark(
                    x: .value("Dia", index),
                    y: .value("Cotação", point.rate.doubleValue)
                )
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Color.positive)
                .accessibilityLabel(dayLabel(for: index))
                .accessibilityValue(point.rate.formatted(.currency(code: to.code).precision(.fractionLength(2...4))))
            }

            if let last = points.last {
                PointMark(
                    x: .value("Dia", points.count - 1),
                    y: .value("Cotação", last.rate.doubleValue)
                )
                .symbol {
                    Circle()
                        .fill(Color.positive)
                        .frame(width: 7, height: 7)
                        .overlay { Circle().stroke(.cardBackground, lineWidth: 2) }
                }
            }
        }
        // O eixo X é por posição, e não por data: assim os fins de semana
        // (sem cotação) não abrem buracos na linha.
        .chartXScale(domain: 0...(points.count - 1))
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks(values: xLabelIndices) { value in
                if let index = value.as(Int.self) {
                    AxisValueLabel(anchor: labelAnchor(for: index)) {
                        Text(dayLabel(for: index))
                    }
                    .font(.caption2)
                    .foregroundStyle(Color.chartLabel)
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: yGridValues) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                    .foregroundStyle(Color.cardBorder)
                AxisValueLabel {
                    if let rate = value.as(Double.self) {
                        Text(rate, format: .number.precision(.significantDigits(3)))
                    }
                }
                .font(.caption2)
                .foregroundStyle(Color.chartLabel)
            }
        }
    }

    private var rates: [Double] {
        points.map(\.rate.doubleValue)
    }

    /// Uma folga acima e abaixo dos valores, para a linha não encostar nas bordas.
    private var yDomain: ClosedRange<Double> {
        let low = rates.min() ?? 0
        let high = rates.max() ?? 1
        let span = high > low ? high - low : max(abs(high) * 0.01, 0.0001)
        return (low - span * 0.3)...(high + span * 0.3)
    }

    /// As três linhas de grade do Figma: perto do topo, no meio e perto da base.
    private var yGridValues: [Double] {
        let low = rates.min() ?? 0
        let high = rates.max() ?? 1
        let span = high > low ? high - low : max(abs(high) * 0.01, 0.0001)
        return [high + span * 0.15, (low + high) / 2, low - span * 0.15]
    }

    /// Rótulos no primeiro, no do meio e no último ponto ("Seg … Qui … Hoje").
    private var xLabelIndices: [Int] {
        Array(Set([0, (points.count - 1) / 2, points.count - 1])).sorted()
    }

    private func labelAnchor(for index: Int) -> UnitPoint {
        if index == 0 { return .topLeading }
        if index == points.count - 1 { return .topTrailing }
        return .top
    }

    /// "Hoje" para o fechamento de hoje; senão o dia da semana (7 dias) ou a data.
    private func dayLabel(for index: Int) -> String {
        guard points.indices.contains(index) else { return "" }
        let date = points[index].date
        if Calendar.current.isDateInToday(date) { return "Hoje" }
        if period == .week {
            return date.formatted(.dateTime.weekday(.abbreviated))
                .replacingOccurrences(of: ".", with: "")
                .capitalized
        }
        return date.formatted(.dateTime.day().month(.twoDigits))
    }
}

#if DEBUG
#Preview {
    @Previewable @State var period = HomeViewModel.HistoryPeriod.week
    let rates: [Decimal] = [5.18, 5.20, 5.19, 5.22, 5.21, 5.23, 5.24]

    RateEvolutionCard(
        from: .usd,
        to: .brl,
        points: rates.enumerated().map { index, rate in
            RatePoint(date: Calendar.current.date(byAdding: .day, value: index - 6, to: .now)!, rate: rate)
        },
        periodChange: 0.0116,
        period: $period
    )
    .padding()
    .background(.appBackground)
}
#endif
