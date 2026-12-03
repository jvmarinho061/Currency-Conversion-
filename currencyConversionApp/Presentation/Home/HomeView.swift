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
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var path: [Route] = []
    private let makeQuoteList: () -> QuoteListView
    private let onSelectTheme: (AppTheme) -> Void

    init(
        viewModel: HomeViewModel,
        makeQuoteList: @escaping () -> QuoteListView,
        onSelectTheme: @escaping (AppTheme) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.makeQuoteList = makeQuoteList
        self.onSelectTheme = onSelectTheme
    }

    var body: some View {
        // A coluna da Home é sempre a mesma view; só a lista ao lado entra e
        // sai. Assim, abrir ou fechar o aparelho não recria a Home.
        HStack(spacing: 0) {
            homeColumn
                .frame(maxWidth: .infinity)

            if showsQuoteListBeside {
                Rectangle()
                    .fill(.cardBorder)
                    .frame(width: 1)
                    .ignoresSafeArea()

                // A `QuoteListView` não tem `NavigationStack` próprio; aqui ela
                // precisa de um para mostrar o título e o seletor de moeda.
                NavigationStack {
                    makeQuoteList()
                }
                .frame(maxWidth: .infinity)
            }
        }
        // A seção carrega uma vez; a taxa, sempre que o par de moedas muda;
        // os gráficos, sempre que o par ou o período mudam. O SwiftUI cancela
        // a carga anterior sozinho quando o `id` muda.
        .task { await viewModel.loadWatchlist() }
        .task(id: viewModel.currencyPair) { await viewModel.loadRate() }
        .task(id: viewModel.historyQuery) { await viewModel.loadHistory() }
        .onChange(of: isAmountFocused) { _, isFocused in
            if !isFocused { viewModel.formatAmount() }
        }
        // Se "Ver todas" estava aberto e o aparelho foi aberto, a lista já
        // aparece ao lado: fecha a cópia empilhada para não mostrá-la duas vezes.
        .onChange(of: showsQuoteListBeside) { _, isBeside in
            if isBeside { path.removeAll() }
        }
    }

    /// Com a tela larga (iPhone Duo aberto, iPad), a lista de cotações aparece
    /// ao lado da Home, em vez de ser aberta pelo "Ver todas".
    private var showsQuoteListBeside: Bool {
        horizontalSizeClass == .regular
    }

    private var homeColumn: some View {
        NavigationStack(path: $path) {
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

                    // Com a lista completa ao lado, esta seção seria repetida.
                    if !showsQuoteListBeside {
                        WatchlistSection(
                            state: viewModel.watchlistState,
                            seeAllValue: Route.quoteList,
                            onRetry: { Task { await viewModel.loadWatchlist() } }
                        )
                        .padding(.top, 32)
                    }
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
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("câmbio.")
                    .font(.title2.bold())
                    .foregroundStyle(.brand)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                ThemeToggleButton(onSelect: onSelectTheme)
            }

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
#Preview("Fechado") {
    let repository = PreviewQuoteRepository()
    HomeView(
        viewModel: HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
            fetchWatchlist: FetchWatchlistUseCase(repository: repository),
            fetchRateHistory: FetchRateHistoryUseCase(repository: repository)
        ),
        makeQuoteList: {
            QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: repository)))
        },
        onSelectTheme: { _ in }
    )
}

#Preview("Aberto (duas telas)", traits: .landscapeLeft) {
    let repository = PreviewQuoteRepository()
    HomeView(
        viewModel: HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
            fetchWatchlist: FetchWatchlistUseCase(repository: repository),
            fetchRateHistory: FetchRateHistoryUseCase(repository: repository)
        ),
        makeQuoteList: {
            QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: repository)))
        },
        onSelectTheme: { _ in }
    )
    .environment(\.horizontalSizeClass, .regular)
}
#endif
