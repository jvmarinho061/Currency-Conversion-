/// Guarda as conversões favoritas para as próximas aberturas do app.
struct SaveFavoritesUseCase {
    let repository: any FavoritesRepository

    func execute(_ favorites: [FavoriteConversion]) {
        repository.save(favorites)
    }
}
