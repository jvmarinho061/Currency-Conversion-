/// Contrato para guardar as conversões favoritas.
protocol FavoritesRepository {
    /// As favoritas salvas, na ordem em que foram guardadas.
    func savedFavorites() -> [FavoriteConversion]
    /// Substitui a lista salva inteira.
    func save(_ favorites: [FavoriteConversion])
}
