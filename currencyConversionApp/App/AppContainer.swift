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

    init(httpClient: any HTTPClient = URLSession.shared, defaults: UserDefaults = .standard) {
        awesomeAPI = AwesomeAPIQuoteRepository(httpClient: httpClient)

        let themeRepository = UserDefaultsThemeRepository(defaults: defaults)
        themeViewModel = ThemeViewModel(
            loadTheme: LoadThemeUseCase(repository: themeRepository),
            saveTheme: SaveThemeUseCase(repository: themeRepository)
        )
    }

    func makeMainView() -> MainTabView {
        MainTabView(home: makeHomeView(), themeViewModel: themeViewModel)
    }

    private func makeHomeView() -> HomeView {
        let viewModel = HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: awesomeAPI),
            fetchWatchlist: FetchWatchlistUseCase(repository: awesomeAPI),
            fetchRateHistory: FetchRateHistoryUseCase(repository: awesomeAPI)
        )
        // A Home recebe uma "fábrica" da lista: sabe abri-la, mas não sabe
        // montá-la. A montagem continua concentrada aqui.
        return HomeView(
            viewModel: viewModel,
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
