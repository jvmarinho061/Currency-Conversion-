import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct HomeViewModelTests {
    let repository = QuoteRepositorySpy()
    let historyRepository = RateHistoryRepositorySpy()
    let favorites = FavoritesStore.fixture()
    /// Fixo em português do Brasil: "1.000,00", vírgula decimal.
    let locale = Locale(identifier: "pt_BR")

    func makeViewModel(from: Currency, to: Currency, amount: Decimal) -> HomeViewModel {
        HomeViewModel(
            fetchExchangeRate: FetchExchangeRateUseCase(repository: repository),
            fetchWatchlist: FetchWatchlistUseCase(repository: repository),
            fetchRateHistory: FetchRateHistoryUseCase(repository: historyRepository),
            favorites: favorites,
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

    // MARK: - Favoritas

    @Test func favoritarGuardaOParEOValorDigitado() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.amountText = "1.250,50"

        viewModel.toggleFavorite()

        #expect(viewModel.isFavorite)
        #expect(favorites.favorites == [.fixture(from: .usd, to: .brl, amount: Decimal(string: "1250.5")!)])
    }

    @Test func favoritarDeNovoRemove() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        viewModel.toggleFavorite()
        viewModel.toggleFavorite()

        #expect(!viewModel.isFavorite)
        #expect(favorites.favorites.isEmpty)
    }

    @Test func mudarOValorOuInverterApagaAEstrela() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.toggleFavorite()

        viewModel.amountText = "999"
        #expect(!viewModel.isFavorite)

        viewModel.amountText = "1000"
        #expect(viewModel.isFavorite)

        viewModel.swapCurrencies()
        #expect(!viewModel.isFavorite)
    }

    @Test(arguments: ["12,345", "12,355", "0,999"])
    func continuaFavoritaDepoisDeFormatarOValor(texto: String) {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.amountText = texto
        viewModel.toggleFavorite()

        viewModel.formatAmount()

        #expect(viewModel.isFavorite)
    }

    @Test(arguments: ["", "abc", "0", "0,001"])
    func valorVazioInvalidoOuZeroNaoPodeSerFavoritado(texto: String) {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.amountText = texto

        viewModel.toggleFavorite()

        #expect(viewModel.favoriteConversion == nil)
        #expect(!viewModel.isFavorite)
        #expect(favorites.favorites.isEmpty)
    }

    // MARK: - Gráficos

    /// `count` fechamentos de USD em BRL, subindo 0,01 por dia a partir de 5.
    func stubHistory(count: Int) {
        historyRepository.pointsByPair[CurrencyPair(base: .usd, target: .brl)] = (0..<count).map { day in
            .fixture(day: day, rate: 5 + Decimal(day) / 100)
        }
    }

    @Test func carregaOHistoricoComUmFechamentoExtraDeBase() async {
        stubHistory(count: 8)
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        await viewModel.loadHistory()

        // 7 pontos na linha e 7 barras, a partir de 8 fechamentos.
        #expect(historyRepository.requests.last?.count == 8)
        #expect(viewModel.historyPoints.count == 7)
        #expect(viewModel.recentDailyChanges.count == 7)
        // De 5,01 (primeiro ponto exibido) para 5,07.
        #expect(viewModel.historyPeriodChange == Decimal(string: "5.07")! / Decimal(string: "5.01")! - 1)
    }

    @Test func periodoMaiorPedeMaisFechamentosMasMantemSeteBarras() async {
        stubHistory(count: 31)
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        viewModel.historyPeriod = .month

        await viewModel.loadHistory()

        #expect(historyRepository.requests.last?.count == 31)
        #expect(viewModel.historyPoints.count == 30)
        #expect(viewModel.recentDailyChanges.count == HomeViewModel.dailyChangeCount)
    }

    @Test func inverterOuMudarOPeriodoMudaAQueryDoHistorico() {
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)
        let original = viewModel.historyQuery

        viewModel.swapCurrencies()
        #expect(viewModel.historyQuery.pair == CurrencyPair(base: .brl, target: .usd))

        viewModel.historyPeriod = .quarter
        #expect(viewModel.historyQuery.period == .quarter)
        #expect(viewModel.historyQuery != original)
    }

    @Test func historicoDeParInexistenteFicaIndisponivel() async {
        let viewModel = makeViewModel(from: .btc, to: .jpy, amount: 1)

        await viewModel.loadHistory()

        #expect(viewModel.historyState == .unavailable)
        #expect(viewModel.historyPoints.isEmpty)
    }

    @Test func falhaDeRedeMostraErroNosGraficos() async {
        historyRepository.error = URLError(.notConnectedToInternet)
        let viewModel = makeViewModel(from: .usd, to: .brl, amount: 1000)

        await viewModel.loadHistory()

        #expect(viewModel.historyState == .failed)
    }
}
