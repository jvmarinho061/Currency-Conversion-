import SwiftUI

/// Composition Root: o único lugar do app que conhece os tipos concretos e
/// decide como eles se conectam.
final class AppContainer {
    // Criado uma vez e compartilhado, para que o cache de pares disponíveis
    // dure enquanto o app estiver aberto.
    private let quoteRepository: any CurrencyQuoteRepository

    init(httpClient: any HTTPClient = URLSession.shared) {
        quoteRepository = AwesomeAPIQuoteRepository(httpClient: httpClient)
    }

    func makeHomeView() -> HomeView {
        let fetchQuotes = FetchQuotesUseCase(repository: quoteRepository)
        return HomeView(viewModel: HomeViewModel(fetchQuotes: fetchQuotes))
    }
}
