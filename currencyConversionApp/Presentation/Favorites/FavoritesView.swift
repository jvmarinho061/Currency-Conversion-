import SwiftUI

/// A aba "Favoritas": as conversões guardadas, com o valor convertido pela
/// cotação atual. Tocar numa delas abre a Home já preenchida, com estado próprio.
///
/// Recebe uma função que fabrica essa tela: sabe abri-la, mas não montá-la.
struct FavoritesView: View {
    @State private var viewModel: FavoritesViewModel
    private let makeHome: (FavoriteConversion) -> HomeView

    init(viewModel: FavoritesViewModel, makeHome: @escaping (FavoriteConversion) -> HomeView) {
        _viewModel = State(initialValue: viewModel)
        self.makeHome = makeHome
    }

    var body: some View {
        NavigationStack {
            content
                .background(.appBackground)
                .navigationTitle("Favoritas")
                // Fica fora do `content` para que a tela aberta continue de pé
                // quando a última favorita é desmarcada dentro dela.
                .navigationDestination(for: FavoriteConversion.self, destination: makeHome)
                // Roda sempre que a lista aparece, então as cotações são as atuais.
                .task { await viewModel.loadRates() }
                // Uma favorita pode chegar com a lista na tela (outra janela no
                // iPad). Remover não pede nada: as taxas já estão aqui.
                .onChange(of: viewModel.pairs) { oldPairs, newPairs in
                    if !newPairs.isSubset(of: oldPairs) { reload() }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.favorites.isEmpty {
            ContentUnavailableView(
                "Sem favoritas",
                systemImage: "star",
                description: Text("Toque na estrela do conversor para guardar uma conversão aqui.")
            )
        } else {
            favoriteList
        }
    }

    private var favoriteList: some View {
        List {
            Section {
                ForEach(viewModel.favorites) { favorite in
                    NavigationLink(value: favorite) {
                        FavoriteRow(favorite: favorite, rateState: viewModel.rateState(for: favorite))
                    }
                    .swipeActions {
                        Button("Excluir", systemImage: "trash", role: .destructive) {
                            withAnimation { viewModel.remove(favorite) }
                        }
                        // Sem isto, herdaria o verde de destaque da `MainTabView`.
                        .tint(.red)
                    }
                }
                .listRowBackground(Color.cardBackground)
            } footer: {
                footer
            }
        }
        .scrollContentBackground(.hidden)
        .refreshable { await viewModel.loadRates() }
    }

    @ViewBuilder
    private var footer: some View {
        if viewModel.ratesState == .failed {
            HStack {
                Text("Não foi possível obter as cotações.")
                Spacer()
                Button("Tentar novamente", action: reload)
                    .fontWeight(.medium)
            }
            .font(.footnote)
        } else if let lastUpdate = viewModel.lastUpdate {
            Text("Atualizado às \(lastUpdate, format: .dateTime.hour().minute())")
        }
    }

    private func reload() {
        Task { await viewModel.loadRates() }
    }
}

#if DEBUG
#Preview("Com favoritas") {
    FavoritesView.preview(favorites: [
        FavoriteConversion(pair: CurrencyPair(base: .usd, target: .brl), amount: 1000),
        FavoriteConversion(pair: CurrencyPair(base: .brl, target: .jpy), amount: 250),
        FavoriteConversion(pair: CurrencyPair(base: .btc, target: .ars), amount: 2),
    ])
}

#Preview("Vazia") {
    FavoritesView.preview(favorites: [])
}

private extension FavoritesView {
    static func preview(favorites: [FavoriteConversion]) -> FavoritesView {
        let repository = PreviewQuoteRepository()
        let store = FavoritesStore.preview(favorites: favorites)
        return FavoritesView(
            viewModel: FavoritesViewModel(
                store: store,
                fetchExchangeRates: FetchExchangeRatesUseCase(repository: repository)
            ),
            makeHome: { favorite in
                HomeView(
                    viewModel: HomeViewModel(
                        fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
                        fetchWatchlist: FetchWatchlistUseCase(repository: repository),
                        fetchRateHistory: FetchRateHistoryUseCase(repository: repository),
                        favorites: store,
                        from: favorite.pair.base,
                        to: favorite.pair.target,
                        amount: favorite.amount
                    ),
                    ownsNavigationStack: false,
                    makeQuoteList: {
                        QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: repository)))
                    },
                    onSelectTheme: { _ in }
                )
            }
        )
    }
}
#endif
