import Foundation
import Observation

/// Estado e ações da Home: o conversor, os gráficos do par e a seção
/// "De olho no câmbio".
///
/// Recebe os casos de uso prontos no `init`. Digitar um valor **não**
/// faz requisição: a taxa e o histórico são buscados só quando o par (ou o
/// período do gráfico) muda, e a conversão é recalculada localmente a cada tecla.
@Observable
final class HomeViewModel {
    enum RateState: Equatable {
        case loading
        case loaded(ExchangeRate)
        /// A API não tem cotação para o par, em nenhum sentido.
        case unavailable
        case failed
    }

    enum WatchlistState: Equatable {
        case loading
        case loaded([CurrencyQuote])
        case failed
    }

    enum HistoryState: Equatable {
        case loading
        case loaded(RateHistory)
        /// Moedas iguais, ou a API não tem histórico do par em nenhum sentido.
        case unavailable
        case failed
    }

    enum HistoryPeriod: Int, CaseIterable, Identifiable {
        case week = 7
        case month = 30
        case quarter = 90

        var id: Int { rawValue }
        var label: String { "\(rawValue) dias" }
    }

    struct HistoryQuery: Hashable {
        let pair: CurrencyPair
        let period: HistoryPeriod
    }
    static let dailyChangeCount = 7

    let currencies: [Currency] = Currency.supported
    var fromCurrency: Currency
    var toCurrency: Currency
    var amountText: String
    var historyPeriod: HistoryPeriod = .week

    private(set) var rateState: RateState = .loading
    private(set) var watchlistState: WatchlistState = .loading
    private(set) var historyState: HistoryState = .loading

    private let fetchExchangeRate: FetchExchangeRateUseCase
    private let fetchWatchlist: FetchWatchlistUseCase
    private let fetchRateHistory: FetchRateHistoryUseCase
    private let favorites: FavoritesStore
    /// Define vírgula ou ponto como separador. Injetado para os testes não
    /// dependerem do idioma do aparelho.
    private let locale: Locale

    init(
        fetchExchangeRate: FetchExchangeRateUseCase,
        fetchWatchlist: FetchWatchlistUseCase,
        fetchRateHistory: FetchRateHistoryUseCase,
        favorites: FavoritesStore,
        from: Currency = .usd,
        to: Currency = .brl,
        amount: Decimal = 1000,
        locale: Locale = .current
    ) {
        self.fetchExchangeRate = fetchExchangeRate
        self.fetchWatchlist = fetchWatchlist
        self.fetchRateHistory = fetchRateHistory
        self.favorites = favorites
        self.fromCurrency = from
        self.toCurrency = to
        self.locale = locale
        self.amountText = Self.format(amount, locale: locale)
    }

    // MARK: - Valores derivados

    /// O par atual. A View o usa como `id` do `.task`, para buscar a taxa de novo
    /// sempre que uma das moedas mudar.
    var currencyPair: CurrencyPair {
        CurrencyPair(base: fromCurrency, target: toCurrency)
    }

    var rate: ExchangeRate? {
        if case .loaded(let rate) = rateState { rate } else { nil }
    }

    /// O valor digitado como número, ou `nil` se o texto não for um número.
    var amount: Decimal? {
        parse(amountText)
    }

    /// "Você recebe". `nil` enquanto não há taxa ou se o valor digitado for inválido.
    var convertedAmount: Decimal? {
        guard let rate, let amount else { return nil }
        return rate.convert(amount)
    }

    var formattedConvertedAmount: String? {
        convertedAmount.map { Self.format($0, locale: locale) }
    }

    /// A conversão atual como favorita, ou `nil` se não houver um valor positivo.
    ///
    /// Usa o valor como `formatAmount` o exibe, com 2 casas. Assim, a estrela
    /// não se apaga quando o campo perde o foco e "12,345" vira "12,34".
    var favoriteConversion: FavoriteConversion? {
        guard
            let amount,
            let displayedAmount = parse(Self.format(amount, locale: locale)),
            displayedAmount > 0
        else { return nil }
        return FavoriteConversion(pair: currencyPair, amount: displayedAmount)
    }

    var isFavorite: Bool {
        favoriteConversion.map(favorites.contains) ?? false
    }

    var historyQuery: HistoryQuery {
        HistoryQuery(pair: currencyPair, period: historyPeriod)
    }

    /// Quantos fechamentos pedir: os do maior gráfico, mais um que serve de
    /// base para a variação do primeiro dia.
    var historyCloseCount: Int {
        max(historyPeriod.rawValue, Self.dailyChangeCount) + 1
    }

    var history: RateHistory? {
        if case .loaded(let history) = historyState { history } else { nil }
    }

    /// Os pontos da linha do gráfico de cotação, para o período escolhido.
    var historyPoints: [RatePoint] {
        history?.points(last: historyPeriod.rawValue) ?? []
    }

    /// "+1,16% em 7 dias".
    var historyPeriodChange: Decimal? {
        history?.change(overLast: historyPeriod.rawValue)
    }

    /// As barras do gráfico "Variação diária": sempre as mais recentes.
    var recentDailyChanges: [RateChange] {
        Array(history?.dailyChanges.suffix(Self.dailyChangeCount) ?? [])
    }

    // MARK: - Ações

    func swapCurrencies() {
        (fromCurrency, toCurrency) = (toCurrency, fromCurrency)
    }

    /// Reescreve o valor digitado no formato padrão ("1000" vira "1.000,00").
    /// Chamado quando o campo perde o foco.
    func formatAmount() {
        guard let amount else { return }
        amountText = Self.format(amount, locale: locale)
    }

    /// Guarda a conversão atual nas favoritas, ou a remove se já estiver lá.
    func toggleFavorite() {
        guard let favoriteConversion else { return }
        favorites.toggle(favoriteConversion)
    }

    /// Busca a taxa do par atual, mostrando o carregamento.
    func loadRate() async {
        rateState = .loading
        await fetchRate()
    }

    func loadWatchlist() async {
        watchlistState = .loading
        await fetchWatchlistQuotes()
    }

    /// Busca o histórico do par e do período atuais, mostrando o carregamento.
    func loadHistory() async {
        historyState = .loading
        await fetchHistory()
    }
    func refresh() async {
        async let rate: Void = fetchRate()
        async let history: Void = fetchHistory()
        async let watchlist: Void = fetchWatchlistQuotes()
        _ = await (rate, history, watchlist)
    }

    // MARK: - Privado

    private func fetchRate() async {
        let pair = currencyPair
        do {
            let rate = try await fetchExchangeRate.execute(from: pair.base, to: pair.target)
            guard isStillRelevant(pair) else { return }
            rateState = .loaded(rate)
        } catch ExchangeRateError.unavailable {
            guard isStillRelevant(pair) else { return }
            rateState = .unavailable
        } catch {
            guard isStillRelevant(pair) else { return }
            rateState = .failed
        }
    }

    private func fetchWatchlistQuotes() async {
        do {
            let quotes = try await fetchWatchlist.execute()
            guard !Task.isCancelled else { return }
            watchlistState = .loaded(quotes)
        } catch {
            guard !Task.isCancelled else { return }
            watchlistState = .failed
        }
    }

    private func fetchHistory() async {
        let query = historyQuery
        do {
            let history = try await fetchRateHistory.execute(
                from: query.pair.base,
                to: query.pair.target,
                closes: historyCloseCount
            )
            guard isStillRelevant(query) else { return }
            historyState = .loaded(history)
        } catch ExchangeRateError.unavailable {
            guard isStillRelevant(query) else { return }
            historyState = .unavailable
        } catch {
            guard isStillRelevant(query) else { return }
            historyState = .failed
        }
    }

    /// Uma resposta só vale se a tarefa não foi cancelada e o par ainda é o mesmo.
    private func isStillRelevant(_ pair: CurrencyPair) -> Bool {
        !Task.isCancelled && pair == currencyPair
    }

    /// O mesmo para o histórico, que também depende do período escolhido.
    private func isStillRelevant(_ query: HistoryQuery) -> Bool {
        !Task.isCancelled && query == historyQuery
    }

    private func parse(_ text: String) -> Decimal? {
        try? Decimal(text, format: .number.locale(locale), lenient: true)
    }

    private static func format(_ amount: Decimal, locale: Locale) -> String {
        amount.formatted(.number.precision(.fractionLength(2)).locale(locale))
    }
}
