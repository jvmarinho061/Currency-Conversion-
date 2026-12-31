import Foundation
@testable import currencyConversionApp

/// Guarda as favoritas em memória e registra cada lista salva.
@MainActor
final class FavoritesRepositorySpy: FavoritesRepository {
    var favorites: [FavoriteConversion]
    private(set) var savedLists: [[FavoriteConversion]] = []

    init(favorites: [FavoriteConversion] = []) {
        self.favorites = favorites
    }

    func savedFavorites() -> [FavoriteConversion] {
        favorites
    }

    func save(_ favorites: [FavoriteConversion]) {
        self.favorites = favorites
        savedLists.append(favorites)
    }
}

extension FavoritesStore {
    /// Um store ligado ao dublê, montado como no AppContainer.
    static func fixture(repository: FavoritesRepositorySpy? = nil) -> FavoritesStore {
        let repository = repository ?? FavoritesRepositorySpy()
        return FavoritesStore(
            loadFavorites: LoadFavoritesUseCase(repository: repository),
            saveFavorites: SaveFavoritesUseCase(repository: repository)
        )
    }
}

extension FavoriteConversion {
    static func fixture(from: Currency = .usd, to: Currency = .brl, amount: Decimal = 1000) -> FavoriteConversion {
        FavoriteConversion(pair: CurrencyPair(base: from, target: to), amount: amount)
    }
}
