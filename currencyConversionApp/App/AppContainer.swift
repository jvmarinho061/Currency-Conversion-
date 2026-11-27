import SwiftUI

/// Composition Root: o único lugar do app que conhece os tipos concretos e
/// decide como eles se conectam.
///
/// Fluxo: URLSession → AwesomeAPIQuoteRepository → casos de uso → ViewModels → Views
final class AppContainer {
    // Criado uma vez e compartilhado, para que o cache de pares disponíveis
    // dure enquanto o app estiver aberto.
    private let quoteRepository: any CurrencyQuoteRepository

    init(httpClient: any HTTPClient = URLSession.shared) {
        quoteRepository = AwesomeAPIQuoteRepository(httpClient: httpClient)
    }

    func makeMainView() -> MainTabView {
        MainTabView(home: makeHomeView())
    }

    private func makeHomeView() -> HomeView {
        let viewModel = HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: quoteRepository),
            fetchWatchlist: FetchWatchlistUseCase(repository: quoteRepository)
        )
        // A Home recebe uma "fábrica" da lista: sabe abri-la, mas não sabe
        // montá-la. A montagem continua concentrada aqui.
        return HomeView(viewModel: viewModel, makeQuoteList: makeQuoteListView)
    }

    private func makeQuoteListView() -> QuoteListView {
        QuoteListView(viewModel: QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: quoteRepository)))
    }
}
