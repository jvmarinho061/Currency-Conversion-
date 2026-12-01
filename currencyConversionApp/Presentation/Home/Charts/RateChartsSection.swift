import SwiftUI

/// A seção "Variação das moedas": os dois gráficos do par escolhido no conversor.
///
/// Recebe só dados prontos e uma ação; quem decide quando recarregar é a
/// `HomeView` (pelo `.task(id:)`), e quem calcula os valores é o ViewModel.
struct RateChartsSection: View {
    let from: Currency
    let to: Currency
    let state: HomeViewModel.HistoryState
    let points: [RatePoint]
    let periodChange: Decimal?
    let dailyChanges: [RateChange]
    @Binding var period: HomeViewModel.HistoryPeriod
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Variação das moedas")
                .font(.headline)
                .foregroundStyle(.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("\(from.code) em \(to.code) • par selecionado no conversor")
                .font(.caption2)
                .foregroundStyle(.chartLabel)
                .padding(.top, 4)

            content
                .padding(.top, 12)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading, .loaded:
            // No carregamento os cards recebem listas vazias e mostram o
            // indicador no lugar do gráfico, mantendo o seletor de período.
            let isLoaded = state != .loading
            VStack(spacing: 16) {
                RateEvolutionCard(
                    from: from,
                    to: to,
                    points: isLoaded ? points : [],
                    periodChange: periodChange,
                    period: $period
                )
                DailyChangeCard(from: from, to: to, changes: isLoaded ? dailyChanges : [])
            }

        case .unavailable:
            message(
                from == to
                    ? "Escolha duas moedas diferentes para ver a variação."
                    : "Não há histórico de cotação entre \(from.code) e \(to.code).",
                systemImage: "chart.line.flattrend.xyaxis"
            )

        case .failed:
            message("Não foi possível carregar o histórico.", systemImage: "wifi.exclamationmark") {
                Button("Tentar novamente", action: onRetry)
                    .font(.footnote.weight(.medium))
            }
        }
    }

    private func message(
        _ text: String,
        systemImage: String,
        @ViewBuilder action: () -> some View = { EmptyView() }
    ) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.textSecondary)
            Text(text)
                .font(.footnote)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
            action()
        }
        .frame(maxWidth: .infinity, minHeight: 160)
        .padding(17)
        .cardStyle(cornerRadius: 20)
    }
}
