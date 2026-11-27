import Foundation
import Observation

/// Estado e ações da Home: o conversor e a seção "De olho no câmbio".
///
/// Recebe os dois casos de uso prontos no `init`. Digitar um valor **não**
/// faz requisição: a taxa é buscada só quando o par muda, e a conversão é
/// recalculada localmente a cada tecla.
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

    let currencies: [Currency] = Currency.supported
    var fromCurrency: Currency
    var toCurrency: Currency
    /// O texto do campo "Você converte", exatamente como o usuário digitou.
    var amountText: String

    private(set) var rateState: RateState = .loading
    private(set) var watchlistState: WatchlistState = .loading

    private let fetchExchangeRate: FetchExchangeRateUseCase
    private let fetchWatchlist: FetchWatchlistUseCase
    /// Define vírgula ou ponto como separador. Injetado para os testes não
    /// dependerem do idioma do aparelho.
    private let locale: Locale

    init(
        fetchExchangeRate: FetchExchangeRateUseCase,
        fetchWatchlist: FetchWatchlistUseCase,
        from: Currency = .usd,
        to: Currency = .brl,
        amount: Decimal = 1000,
        locale: Locale = .current
    ) {
        self.fetchExchangeRate = fetchExchangeRate
        self.fetchWatchlist = fetchWatchlist
        self.fromCurrency = from
        self.toCurrency = to
        self.locale = locale
        self.amountText = amount.formatted(Self.amountStyle(locale: locale))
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
        try? Decimal(amountText, format: .number.locale(locale), lenient: true)
    }

    /// "Você recebe". `nil` enquanto não há taxa ou se o valor digitado for inválido.
    var convertedAmount: Decimal? {
        guard let rate, let amount else { return nil }
        return rate.convert(amount)
    }

    var formattedConvertedAmount: String? {
        convertedAmount.map { $0.formatted(Self.amountStyle(locale: locale)) }
    }

    // MARK: - Ações

    func swapCurrencies() {
        (fromCurrency, toCurrency) = (toCurrency, fromCurrency)
    }

    /// Reescreve o valor digitado no formato padrão ("1000" vira "1.000,00").
    /// Chamado quando o campo perde o foco.
    func formatAmount() {
        guard let amount else { return }
        amountText = amount.formatted(Self.amountStyle(locale: locale))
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

    /// Pull-to-refresh: atualiza as duas partes ao mesmo tempo, mantendo o
    /// conteúdo atual na tela até as respostas chegarem.
    func refresh() async {
        async let rate: Void = fetchRate()
        async let watchlist: Void = fetchWatchlistQuotes()
        _ = await (rate, watchlist)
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

    /// Uma resposta só vale se a tarefa não foi cancelada e o par ainda é o mesmo.
    private func isStillRelevant(_ pair: CurrencyPair) -> Bool {
        !Task.isCancelled && pair == currencyPair
    }

    private static func amountStyle(locale: Locale) -> Decimal.FormatStyle {
        .number.precision(.fractionLength(2)).locale(locale)
    }
}
