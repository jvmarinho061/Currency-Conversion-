import SwiftUI

/// Lista de cotações de uma moeda de referência contra as demais.
///
/// É aberta pelo "Ver todas" da Home. Não tem `NavigationStack` próprio:
/// é empilhada no da Home, que fornece o botão de voltar.
struct QuoteListView: View {
    @State private var viewModel: QuoteListViewModel

    init(viewModel: QuoteListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        content
            .background(.appBackground)
            .navigationTitle("Cotações")
            .toolbar { currencyPicker }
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
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Text("Tentar novamente")
                        .foregroundStyle(.cardBackground)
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
                .listRowBackground(Color.cardBackground)
            } header: {
                Text("1 \(viewModel.selectedCurrency.name) vale")
            } footer: {
                if let lastUpdate = quotes.map(\.updatedAt).max() {
                    Text("Atualizado às \(lastUpdate, format: .dateTime.hour().minute())")
                }
            }
        }
        // Troca o fundo do sistema pelo do app, que fica igual ao da Home ao lado.
        .scrollContentBackground(.hidden)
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
#Preview {
    NavigationStack {
        QuoteListView(
            viewModel: QuoteListViewModel(
                fetchQuotes: FetchQuotesUseCase(repository: PreviewQuoteRepository())
            )
        )
    }
}
#endif
