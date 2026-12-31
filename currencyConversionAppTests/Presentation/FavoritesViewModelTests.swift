import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FavoritesViewModelTests {
    let repository = QuoteRepositorySpy()

    func makeViewModel(favorites: [FavoriteConversion]) -> FavoritesViewModel {
        FavoritesViewModel(
            store: .fixture(repository: FavoritesRepositorySpy(favorites: favorites)),
            fetchExchangeRates: FetchExchangeRatesUseCase(repository: repository)
        )
    }

    @Test func semFavoritasNaoFazRequisicao() async {
        let viewModel = makeViewModel(favorites: [])

        await viewModel.loadRates()

        #expect(repository.callCount == 0)
    }

    @Test func cotaOMesmoParUmaVezSo() async throws {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let viewModel = makeViewModel(favorites: [.fixture(amount: 10), .fixture(amount: 20)])

        await viewModel.loadRates()

        #expect(repository.callCount == 1)
        #expect(repository.receivedPairs.count == 2)  // os dois sentidos do único par
        for favorite in viewModel.favorites {
            guard case .loaded(let rate) = viewModel.rateState(for: favorite) else {
                Issue.record("A favorita deveria ter taxa")
                continue
            }
            #expect(rate.rate == 5)
        }
    }

    @Test func parSemCotacaoFicaIndisponivelSemAfetarOsOutros() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let unavailable = FavoriteConversion.fixture(from: .btc, to: .jpy)
        let viewModel = makeViewModel(favorites: [.fixture(), unavailable])

        await viewModel.loadRates()

        #expect(viewModel.rateState(for: unavailable) == .unavailable)
        #expect(viewModel.rateState(for: .fixture()) != .unavailable)
    }

    @Test func falhaDeRedeMantemAsFavoritasNaLista() async {
        repository.result = .failure(URLError(.notConnectedToInternet))
        let viewModel = makeViewModel(favorites: [.fixture()])

        await viewModel.loadRates()

        #expect(viewModel.favorites == [.fixture()])
        #expect(viewModel.rateState(for: .fixture()) == .failed)
    }

    @Test func moedasIguaisNaoMudamOHorarioDaAtualizacao() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let viewModel = makeViewModel(favorites: [.fixture(), .fixture(from: .eur, to: .eur)])

        await viewModel.loadRates()

        #expect(viewModel.lastUpdate == Date(timeIntervalSince1970: 0))  // a data do `fixture`
    }

    @Test func soMoedasIguaisNaoTemHorarioDeAtualizacao() async {
        let sameCurrency = FavoriteConversion.fixture(from: .eur, to: .eur)
        let viewModel = makeViewModel(favorites: [sameCurrency])

        await viewModel.loadRates()

        #expect(viewModel.rateState(for: sameCurrency) != .unavailable)
        #expect(viewModel.lastUpdate == nil)
    }

    @Test func removerTiraDaListaSemNovaRequisicao() async {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let viewModel = makeViewModel(favorites: [.fixture(amount: 10), .fixture(amount: 20)])
        await viewModel.loadRates()

        viewModel.remove(.fixture(amount: 10))

        #expect(viewModel.favorites == [.fixture(amount: 20)])
        #expect(repository.callCount == 1)
    }

    @Test func favoritaMarcadaNoConversorApareceNaLista() {
        let store = FavoritesStore.fixture()
        let viewModel = FavoritesViewModel(
            store: store,
            fetchExchangeRates: FetchExchangeRatesUseCase(repository: repository)
        )

        store.toggle(.fixture())

        #expect(viewModel.favorites == [.fixture()])
    }
}
