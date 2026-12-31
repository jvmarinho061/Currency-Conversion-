import Observation

/// As conversões favoritas do app, compartilhadas entre o conversor e a aba
/// "Favoritas". Há uma única instância, então marcar numa tela aparece na outra.
///
/// Lê a lista salva uma vez, ao ser criado, e salva a cada mudança.
@Observable
final class FavoritesStore {
    /// Da mais recente para a mais antiga.
    private(set) var favorites: [FavoriteConversion]

    private let saveFavorites: SaveFavoritesUseCase

    init(loadFavorites: LoadFavoritesUseCase, saveFavorites: SaveFavoritesUseCase) {
        self.saveFavorites = saveFavorites
        favorites = loadFavorites.execute()
    }

    func contains(_ favorite: FavoriteConversion) -> Bool {
        favorites.contains(favorite)
    }

    /// Guarda a conversão, ou a remove se ela já for favorita.
    func toggle(_ favorite: FavoriteConversion) {
        if contains(favorite) {
            remove(favorite)
        } else {
            favorites.insert(favorite, at: 0)
            saveFavorites.execute(favorites)
        }
    }

    func remove(_ favorite: FavoriteConversion) {
        favorites.removeAll { $0 == favorite }
        saveFavorites.execute(favorites)
    }
}
