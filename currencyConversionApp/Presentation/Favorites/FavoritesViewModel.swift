import Foundation
import Observation

/// Estado da aba "Favoritas": as conversões guardadas e a taxa atual de cada par.
///
/// A lista vem do aparelho e as taxas, da rede. São estados separados para que
/// uma falha de cotação nunca esconda uma favorita.
@Observable
final class FavoritesViewModel {
    enum RatesState: Equatable {
        case loading
        /// Um par sem cotação em nenhum sentido fica fora do dicionário.
        case loaded([CurrencyPair: ExchangeRate])
        case failed
    }

    private(set) var ratesState: RatesState = .loading

    private let store: FavoritesStore
    private let fetchExchangeRates: FetchExchangeRatesUseCase

    init(store: FavoritesStore, fetchExchangeRates: FetchExchangeRatesUseCase) {
        self.store = store
        self.fetchExchangeRates = fetchExchangeRates
    }

    // MARK: - Valores derivados

    var favorites: [FavoriteConversion] {
        store.favorites
    }

    /// Os pares das favoritas; o mesmo par com valores diferentes conta uma vez.
    var pairs: Set<CurrencyPair> {
        Set(favorites.map(\.pair))
    }

    /// Quando a cotação mais recente da lista foi publicada. `nil` se nenhuma
    /// taxa vem de uma cotação (só há moedas iguais, por exemplo).
    var lastUpdate: Date? {
        guard case .loaded(let rates) = ratesState else { return nil }
        return rates.values.compactMap(\.updatedAt).max()
    }

    func rateState(for favorite: FavoriteConversion) -> HomeViewModel.RateState {
        switch ratesState {
        case .loading: .loading
        case .loaded(let rates): rates[favorite.pair].map { .loaded($0) } ?? .unavailable
        case .failed: .failed
        }
    }

    // MARK: - Ações

    /// Busca as taxas de todas as favoritas numa única requisição. As que já
    /// estão na tela continuam visíveis enquanto a atualização não chega.
    func loadRates() async {
        let requestedPairs = pairs
        guard !requestedPairs.isEmpty else { return }
        if !hasRates(for: requestedPairs) { ratesState = .loading }

        do {
            let rates = try await fetchExchangeRates.execute(for: Array(requestedPairs))
            guard isStillRelevant(requestedPairs) else { return }
            ratesState = .loaded(rates)
        } catch {
            guard isStillRelevant(requestedPairs) else { return }
            ratesState = .failed
        }
    }

    func remove(_ favorite: FavoriteConversion) {
        store.remove(favorite)
    }

    // MARK: - Privado

    private func hasRates(for pairs: Set<CurrencyPair>) -> Bool {
        guard case .loaded(let rates) = ratesState else { return false }
        return pairs.allSatisfy { rates[$0] != nil }
    }

    /// Uma resposta só vale se a tarefa não foi cancelada e ainda cobre todos os
    /// pares da lista. Remover uma favorita durante a carga não a invalida.
    private func isStillRelevant(_ requestedPairs: Set<CurrencyPair>) -> Bool {
        !Task.isCancelled && pairs.isSubset(of: requestedPairs)
    }
}
