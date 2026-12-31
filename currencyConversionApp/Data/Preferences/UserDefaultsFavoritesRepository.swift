import Foundation

/// Guarda as favoritas no `UserDefaults`, como uma lista de dicionários de texto.
///
/// O valor é salvo como texto, com ponto decimal, para não passar por `Double`
/// nem depender do idioma do aparelho. Na leitura, um item inválido (moeda que
/// o app não conhece, valor não numérico) é ignorado sem perder os outros.
struct UserDefaultsFavoritesRepository: FavoritesRepository {
    static let key = "favoriteConversions"

    private enum Field {
        static let base = "base"
        static let target = "target"
        static let amount = "amount"
    }

    private static let locale = Locale(identifier: "en_US_POSIX")

    let defaults: UserDefaults

    func savedFavorites() -> [FavoriteConversion] {
        (defaults.array(forKey: Self.key) ?? []).compactMap { Self.favorite(from: $0) }
    }

    func save(_ favorites: [FavoriteConversion]) {
        defaults.set(favorites.map { Self.record(from: $0) }, forKey: Self.key)
    }

    // MARK: - Privado

    private static func record(from favorite: FavoriteConversion) -> [String: String] {
        [
            Field.base: favorite.pair.base.code,
            Field.target: favorite.pair.target.code,
            Field.amount: NSDecimalNumber(decimal: favorite.amount).description(withLocale: locale),
        ]
    }

    private static func favorite(from record: Any) -> FavoriteConversion? {
        guard
            let record = record as? [String: String],
            let base = currency(code: record[Field.base]),
            let target = currency(code: record[Field.target]),
            let amount = record[Field.amount].flatMap({ Decimal(string: $0, locale: locale) }),
            amount > 0
        else { return nil }
        return FavoriteConversion(pair: CurrencyPair(base: base, target: target), amount: amount)
    }

    private static func currency(code: String?) -> Currency? {
        Currency.supported.first { $0.code == code }
    }
}
