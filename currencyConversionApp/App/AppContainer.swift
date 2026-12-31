import SwiftUI

/// Composition Root: o único lugar do app que conhece os tipos concretos e
/// decide como eles se conectam.
///
/// Fluxo: URLSession → AwesomeAPIQuoteRepository → casos de uso → ViewModels → Views
final class AppContainer {
    // Uma única instância, entregue como os dois contratos do domínio
    // (cotações e histórico), para que o cache de pares disponíveis seja
    // compartilhado e dure enquanto o app estiver aberto.
    private let awesomeAPI: AwesomeAPIQuoteRepository

    // Também única: a Home altera o tema e a `MainTabView` o aplica.
    private let themeViewModel: ThemeViewModel


    private let favoritesStore: FavoritesStore

    init(httpClient: any HTTPClient = URLSession.shared, defaults: UserDefaults = .standard) {
        awesomeAPI = AwesomeAPIQuoteRepository(httpClient: httpClient)

        let themeRepository = UserDefaultsThemeRepository(defaults: defaults)
        themeViewModel = ThemeViewModel(
            loadTheme: LoadThemeUseCase(repository: themeRepository),
            saveTheme: SaveThemeUseCase(repository: themeRepository)
        )

        let favoritesRepository = UserDefaultsFavoritesRepository(defaults: defaults)
        favoritesStore = FavoritesStore(
            loadFavorites: LoadFavoritesUseCase(repository: favoritesRepository),
            saveFavorites: SaveFavoritesUseCase(repository: favoritesRepository)
        )
    }

    func makeMainView() -> MainTabView {
        MainTabView(
            home: makeHomeView(viewModel: makeHomeViewModel(), ownsNavigationStack: true),
            favorites: makeFavoritesView(),
            themeViewModel: themeViewModel
        )
    }

    private func makeFavoritesView() -> FavoritesView {
        FavoritesView(
            viewModel: FavoritesViewModel(
                store: favoritesStore,
                fetchExchangeRates: FetchExchangeRatesUseCase(repository: awesomeAPI)
            ),
            makeHome: makeHomeView(for:)
        )
    }

    /// A Home aberta por uma favorita: a mesma tela, já preenchida e com um
    /// ViewModel próprio, para não alterar a aba "Início".
    private func makeHomeView(for favorite: FavoriteConversion) -> HomeView {
        let viewModel = makeHomeViewModel(
            from: favorite.pair.base,
            to: favorite.pair.target,
            amount: favorite.amount
        )
        return makeHomeView(viewModel: viewModel, ownsNavigationStack: false)
    }

    private func makeHomeViewModel(
        from: Currency = .usd,
        to: Currency = .brl,
        amount: Decimal = 1000
    ) -> HomeViewModel {
        HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: awesomeAPI),
            fetchWatchlist: FetchWatchlistUseCase(repository: awesomeAPI),
            fetchRateHistory: FetchRateHistoryUseCase(repository: awesomeAPI),
            favorites: favoritesStore,
            from: from,
            to: to,
            amount: amount
        )
    }

    private func makeHomeView(viewModel: HomeViewModel, ownsNavigationStack: Bool) -> HomeView {
        // A Home recebe uma "fábrica" da lista: sabe abri-la, mas não sabe
        // montá-la. A montagem continua concentrada aqui.
        return HomeView(
            viewModel: viewModel,
            ownsNavigationStack: ownsNavigationStack,
            makeQuoteList: makeQuoteListView,
            onSelectTheme: { [themeViewModel] theme in
                ThemeTransition.perform { themeViewModel.select(theme) }
            }
        )
    }

    private func makeQuoteListView() -> QuoteListView {
        QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: awesomeAPI)))
    }
}
