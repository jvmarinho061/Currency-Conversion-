/// Lê as conversões favoritas guardadas no aparelho.
struct LoadFavoritesUseCase {
    let repository: any FavoritesRepository

    func execute() -> [FavoriteConversion] {
        repository.savedFavorites()
    }
}
