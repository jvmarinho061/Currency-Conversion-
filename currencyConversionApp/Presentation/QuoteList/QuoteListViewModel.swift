import Foundation
import Observation

@Observable
final class QuoteListViewModel {
    enum State: Equatable {
        case loading
        case loaded([CurrencyQuote])
        case empty
        case failed
    }

    let currencies: [Currency] = Currency.supported
    var selectedCurrency: Currency
    private(set) var state: State = .loading

    private let fetchQuotes: FetchQuotesUseCase

    init(fetchQuotes: FetchQuotesUseCase, initialCurrency: Currency = .usd) {
        self.fetchQuotes = fetchQuotes
        self.selectedCurrency = initialCurrency
    }

    func load() async {
        state = .loading
        await fetch()
    }
    func refresh() async {
        await fetch()
    }

    private func fetch() async {
        let base = selectedCurrency
        do {
            let quotes = try await fetchQuotes.execute(base: base)
            guard isStillRelevant(base) else { return }
            state = quotes.isEmpty ? .empty : .loaded(quotes)
        } catch {
            guard isStillRelevant(base) else { return }
            state = .failed
        }
    }

    private func isStillRelevant(_ base: Currency) -> Bool {
        !Task.isCancelled && base == selectedCurrency
    }
}
