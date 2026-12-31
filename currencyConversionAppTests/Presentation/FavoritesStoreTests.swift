import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FavoritesStoreTests {
    @Test func comecaComAsFavoritasSalvas() {
        let repository = FavoritesRepositorySpy(favorites: [.fixture()])

        #expect(FavoritesStore.fixture(repository: repository).favorites == [.fixture()])
        #expect(repository.savedLists.isEmpty)
    }

    @Test func alternarGuardaEDepoisRemove() {
        let repository = FavoritesRepositorySpy()
        let store = FavoritesStore.fixture(repository: repository)

        store.toggle(.fixture())
        #expect(store.contains(.fixture()))

        store.toggle(.fixture())
        #expect(store.favorites.isEmpty)
        #expect(repository.savedLists == [[.fixture()], []])
    }

    @Test func aMaisRecenteFicaNoTopo() {
        let store = FavoritesStore.fixture()

        store.toggle(.fixture(amount: 1))
        store.toggle(.fixture(amount: 2))

        #expect(store.favorites.map(\.amount) == [2, 1])
    }

    @Test func valorOuSentidoDiferenteEOutraFavorita() {
        let store = FavoritesStore.fixture()
        store.toggle(.fixture(from: .usd, to: .brl, amount: 1000))

        #expect(!store.contains(.fixture(from: .usd, to: .brl, amount: 500)))
        #expect(!store.contains(.fixture(from: .brl, to: .usd, amount: 1000)))
    }
}
