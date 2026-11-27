import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct HomeViewModelTests {
    let repository = QuoteRepositorySpy()
    /// Fixo em português do Brasil: "1.000,00", vírgula decimal.
    let locale = Locale(identifier: "pt_BR")

    func makeViewModel(from: Currency, to: Currency, amount: Decimal) -> HomeViewModel {
        HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
            fetchWatchlist: FetchWatchlistUseCase(repository: repository),
            from: from,
            to: to,
            amount: amount,
            locale: locale
        )
    }

    @Test func formataOValorInicialNoIdiomaDoAparelho() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        #expect(viewModel.amountText == "1.000,00")
        #expect(viewModel.rateState == .loading)
    }

    @Test func converteComATaxaCarregada() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: Decimal(string: "5.24")!)])
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        await viewModel.loadRate()

        #expect(viewModel.convertedAmount == 5240)
        #expect(viewModel.formattedConvertedAmount == "5.240,00")
    }

    @Test func digitarRecalculaSemNovaRequisicao() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        await viewModel.loadRate()

        viewModel.amountText = "12,5"

        #expect(viewModel.convertedAmount == Decimal(string: "62.5"))
        #expect(repository.callCount == 1)
    }

    @Test func textoInvalidoNaoTemValorConvertido() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        await viewModel.loadRate()

        viewModel.amountText = "abc"

        #expect(viewModel.convertedAmount == nil)
    }

    @Test func formatarReescreveOValorDigitado() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.amountText = "250"

        viewModel.formatAmount()

        #expect(viewModel.amountText == "250,00")
    }

    @Test func inverterTrocaAsMoedasEOPar() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        viewModel.swapCurrencies()

        #expect(viewModel.fromCurrency == .brl)
        #expect(viewModel.toCurrency == .usd)
        #expect(viewModel.currencyPair == CurrencyPair(base: .brl, target: .usd))
    }

    @Test func parSemCotacaoFicaIndisponivel() async {
        repository.result = .success([])
        let viewModel = makeViewModel(from: .btc, to: .jpy, amount: 1)

        await viewModel.loadRate()

        #expect(viewModel.rateState == .unavailable)
    }

    @Test func falhaDeRedeMostraErroNaTaxa() async {
        repository.result = .failure(URLError(.notConnectedToInternet))
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        await viewModel.loadRate()

        #expect(viewModel.rateState == .failed)
        #expect(viewModel.convertedAmount == nil)
    }

    @Test func carregaAsMoedasAcompanhadas() async {
        let quotes: [CurrencyQuote] = [.fixture(base: .usd, target: .brl), .fixture(base: .eur, target: .brl)]
        repository.result = .success(quotes)
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        await viewModel.loadWatchlist()

        #expect(viewModel.watchlistState == .loaded(quotes))
    }
}
