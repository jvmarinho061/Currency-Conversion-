import SwiftUI


struct HomeView: View {
    @State private var viewModel: HomeViewModel

    init(viewModel: HomeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Cotações")
                .toolbar { currencyPicker }
        }
        .task(id: viewModel.selectedCurrency) {
            await viewModel.load()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView("Carregando cotações…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .loaded(let quotes):
            quoteList(quotes)

        case .empty:
            ContentUnavailableView(
                "Sem cotações",
                systemImage: "chart.line.flattrend.xyaxis",
                description: Text("Não há cotações disponíveis para \(viewModel.selectedCurrency.name).")
            )

        case .failed:
            ContentUnavailableView {
                Label("Não foi possível carregar", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Verifique sua conexão e tente novamente.")
            } actions: {
                Button("Tentar novamente") {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func quoteList(_ quotes: [CurrencyQuote]) -> some View {
        List {
            Section {
                ForEach(quotes) { quote in
                    QuoteRowView(quote: quote)
                }
            } header: {
                Text("1 \(viewModel.selectedCurrency.name) vale")
            } footer: {
                if let lastUpdate = quotes.map(\.updatedAt).max() {
                    Text("Atualizado às \(lastUpdate, format: .dateTime.hour().minute())")
                }
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    private var currencyPicker: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Picker("Moeda de referência", selection: $viewModel.selectedCurrency) {
                    ForEach(viewModel.currencies) { currency in
                        Text("\(currency.code) · \(currency.name)")
                            .tag(currency)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(viewModel.selectedCurrency.code)
                    Image(systemName: "chevron.down")
                        .imageScale(.small)
                }
                .accessibilityLabel("Moeda de referência: \(viewModel.selectedCurrency.name)")
            }
        }
    }
}

#if DEBUG
/// Repositório falso, só para o Preview. Ele mostra a injeção de dependência
/// na prática: a mesma tela, com dados inventados e sem acessar a rede.
private struct PreviewQuoteRepository: CurrencyQuoteRepository {
    func latestQuotes(base: Currency, targets: [Currency]) async throws -> [CurrencyQuote] {
        targets.enumerated().map { index, target in
            CurrencyQuote(
                base: base,
                target: target,
                bid: Decimal(index + 1) * 1.25,
                percentChange: index.isMultiple(of: 2) ? 0.0123 : -0.0087,
                updatedAt: .now
            )
        }
    }
}

#Preview {
    HomeView(
        viewModel: HomeViewModel(
            fetchQuotes: FetchQuotesUseCase(repository: PreviewQuoteRepository())
        )
    )
}
#endif
