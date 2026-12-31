#if DEBUG
/// Favoritas fixas, só para os Previews: nada é gravado no aparelho.
struct PreviewFavoritesRepository: FavoritesRepository {
    var favorites: [FavoriteConversion] = []

    func savedFavorites() -> [FavoriteConversion] {
        favorites
    }

    func save(_ favorites: [FavoriteConversion]) {}
}

extension FavoritesStore {
    static func preview(favorites: [FavoriteConversion] = []) -> FavoritesStore {
        let repository = PreviewFavoritesRepository(favorites: favorites)
        return FavoritesStore(
            loadFavorites: LoadFavoritesUseCase(repository: repository),
            saveFavorites: SaveFavoritesUseCase(repository: repository)
        )
    }
}
#endif
