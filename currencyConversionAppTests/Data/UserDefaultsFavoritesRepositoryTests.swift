import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct UserDefaultsFavoritesRepositoryTests {
    private func withRepository(_ body: (UserDefaultsFavoritesRepository) throws -> Void) throws {
        let suite = "favorites-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(UserDefaultsFavoritesRepository(defaults: defaults))
    }

    @Test func devolveAsFavoritasSalvasNaMesmaOrdemESemPerderPrecisao() throws {
        try withRepository { repository in
            let favorites: [FavoriteConversion] = [
                .fixture(from: .usd, to: .brl, amount: Decimal(string: "1234567890123.45")!),
                .fixture(from: .brl, to: .usd, amount: Decimal(string: "0.1")!),
            ]

            repository.save(favorites)

            #expect(repository.savedFavorites() == favorites)
        }
    }

    @Test func semNadaSalvoDevolveListaVazia() throws {
        try withRepository { #expect($0.savedFavorites().isEmpty) }
    }

    @Test func ignoraItensInvalidosSemPerderOsValidos() throws {
        try withRepository { repository in
            let records: [Any] = [
                ["base": "XXX", "target": "BRL", "amount": "10"],
                ["base": "USD", "target": "BRL", "amount": "abc"],
                ["base": "USD", "target": "BRL", "amount": "-5"],
                ["base": "USD", "target": "BRL"],
                42,
                ["base": "USD", "target": "BRL", "amount": "12.5"],
            ]
            repository.defaults.set(records, forKey: UserDefaultsFavoritesRepository.key)

            #expect(repository.savedFavorites() == [.fixture(amount: Decimal(string: "12.5")!)])
        }
    }

    @Test func conteudoDeOutroTipoDevolveListaVazia() throws {
        try withRepository { repository in
            repository.defaults.set("corrompido", forKey: UserDefaultsFavoritesRepository.key)
            #expect(repository.savedFavorites().isEmpty)
        }
    }
}
