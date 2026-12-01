import SwiftUI

/// Tela inicial, desenhada a partir do frame "Câmbio • Início" do Figma.
///
/// Monta as partes (cabeçalho, conversor, taxa, "De olho no câmbio") e liga
/// cada uma ao ViewModel. Não sabe de onde vêm os dados nem como a lista de
/// cotações é criada: recebe uma função que a fabrica.
struct HomeView: View {
    /// Destinos que a Home pode abrir no `NavigationStack`.
    enum Route: Hashable {
        case quoteList
    }

    @State private var viewModel: HomeViewModel
    @FocusState private var isAmountFocused: Bool
    private let makeQuoteList: () -> QuoteListView

    init(viewModel: HomeViewModel, makeQuoteList: @escaping () -> QuoteListView) {
        _viewModel = State(initialValue: viewModel)
        self.makeQuoteList = makeQuoteList
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    ConverterCard(
                        amountText: $viewModel.amountText,
                        fromCurrency: $viewModel.fromCurrency,
                        toCurrency: $viewModel.toCurrency,
                        convertedAmount: viewModel.formattedConvertedAmount,
                        isLoadingRate: viewModel.rateState == .loading,
                        currencies: viewModel.currencies,
                        onSwap: { withAnimation { viewModel.swapCurrencies() } },
                        amountFocus: $isAmountFocused
                    )
                    .padding(.top, 20)

                    rateSummary
                        .padding(.top, 28)

                    RateChartsSection(
                        from: viewModel.fromCurrency,
                        to: viewModel.toCurrency,
                        state: viewModel.historyState,
                        points: viewModel.historyPoints,
                        periodChange: viewModel.historyPeriodChange,
                        dailyChanges: viewModel.recentDailyChanges,
                        period: $viewModel.historyPeriod,
                        onRetry: { Task { await viewModel.loadHistory() } }
                    )
                    .padding(.top, 24)

                    WatchlistSection(
                        state: viewModel.watchlistState,
                        seeAllValue: Route.quoteList,
                        onRetry: { Task { await viewModel.loadWatchlist() } }
                    )
                    .padding(.top, 32)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(.appBackground)
            .refreshable { await viewModel.refresh() }
            // O cabeçalho "câmbio." faz o papel da barra de navegação.
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") { isAmountFocused = false }
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .quoteList: makeQuoteList()
                }
            }
        }
        .task { await viewModel.loadWatchlist() }
        .task(id: viewModel.currencyPair) { await viewModel.loadRate() }
        .task(id: viewModel.historyQuery) { await viewModel.loadHistory() }
        .onChange(of: isAmountFocused) { _, isFocused in
            if !isFocused { viewModel.formatAmount() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("câmbio.")
                .font(.title2.bold())
                .foregroundStyle(.brand)
                .accessibilityAddTraits(.isHeader)

            Text("O mundo na sua moeda.")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.textPrimary)
                .padding(.top, 28)

            Text("Converta com clareza. Viaje mais leve.")
                .font(.footnote)
                .foregroundStyle(.textSecondary)
                .padding(.top, 6)
        }
        .padding(.top, 4)
    }

    /// "1 USD = R$ 5,24 • Atualizado às 15:06", ou o motivo de não haver taxa.
    @ViewBuilder
    private var rateSummary: some View {
        switch viewModel.rateState {
        case .loading:
            Text("1 USD = R$ 0,00")
                .font(.caption)
                .redacted(reason: .placeholder)

        case .loaded(let rate):
            HStack(spacing: 8) {
                Text("1 \(rate.from.code) = \(rate.rate, format: .currency(code: rate.to.code).precision(.fractionLength(2...4)))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.positive)
                Text("•  Atualizado às \(rate.updatedAt, format: .dateTime.hour().minute())")
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
            }

        case .unavailable:
            Text("Não há cotação entre \(viewModel.fromCurrency.code) e \(viewModel.toCurrency.code).")
                .font(.caption)
                .foregroundStyle(.textSecondary)

        case .failed:
            HStack {
                Text("Não foi possível obter a taxa.")
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
                Button("Tentar novamente") {
                    Task { await viewModel.loadRate() }
                }
                .font(.caption.weight(.medium))
            }
        }
    }
}

#if DEBUG
#Preview {
    let repository = PreviewQuoteRepository()
    HomeView(
        viewModel: HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
            fetchWatchlist: FetchWatchlistUseCase(repository: repository),
            fetchRateHistory: FetchRateHistoryUseCase(repository: repository)
        ),
        makeQuoteList: {
            QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: repository)))
        }
    )
}
#endif
