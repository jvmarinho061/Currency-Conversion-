import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct QuoteListViewModelTests {
    let repository = QuoteRepositorySpy()

    /// Monta o ViewModel do mesmo jeito que o AppContainer, só que com o dublê.
    func makeViewModel(initialCurrency: Currency) -> QuoteListViewModel {
        QuoteListViewModel(fetchQuotes: FetchQuotesUseCase(repository: repository), initialCurrency: initialCurrency)
    }

    @Test func comecaCarregando() {
        #expect(makeViewModel(initialCurrency: .usd).state == .loading)
    }

    @Test func mostraAsCotacoesDaMoedaSelecionada() async {
        let quotes: [CurrencyQuote] = [.fixture(base: .eur, target: .brl), .fixture(base: .eur, target: .usd)]
        repository.result = .success(quotes)
        let viewModel = makeViewModel(initialCurrency: .eur)

        await viewModel.load()

        #expect(repository.receivedBase == .eur)
        #expect(viewModel.state == .loaded(quotes))
    }

    @Test func ficaVazioQuandoNaoHaCotacoes() async {
        repository.result = .success([])
        let viewModel = makeViewModel(initialCurrency: .usd)

        await viewModel.load()

        #expect(viewModel.state == .empty)
    }

    @Test func mostraFalhaQuandoOCarregamentoDaErro() async {
        repository.result = .failure(URLError(.notConnectedToInternet))
        let viewModel = makeViewModel(initialCurrency: .usd)

        await viewModel.load()

        #expect(viewModel.state == .failed)
    }

    @Test func refreshDepoisDeUmaFalhaVoltaAMostrarAsCotacoes() async {
        repository.result = .failure(URLError(.timedOut))
        let viewModel = makeViewModel(initialCurrency: .usd)
        await viewModel.load()

        let quotes: [CurrencyQuote] = [.fixture(target: .brl)]
        repository.result = .success(quotes)
        await viewModel.refresh()

        #expect(viewModel.state == .loaded(quotes))
    }
}
