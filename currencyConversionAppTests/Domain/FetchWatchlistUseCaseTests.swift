import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FetchWatchlistUseCaseTests {
    let repository = QuoteRepositorySpy()

    @Test func pedeCadaMoedaNaMoedaDeDestino() async throws {
        let useCase = FetchWatchlistUseCase(repository: repository, currencies: [.usd, .eur], target: .brl)

        _ = try await useCase.execute()

        #expect(repository.receivedPairs == [
            CurrencyPair(base: .usd, target: .brl),
            CurrencyPair(base: .eur, target: .brl),
        ])
    }

    @Test func ignoraAPropriaMoedaDeDestino() async throws {
        let useCase = FetchWatchlistUseCase(repository: repository, currencies: [.usd, .brl], target: .brl)

        _ = try await useCase.execute()

        #expect(repository.receivedPairs == [CurrencyPair(base: .usd, target: .brl)])
    }

    @Test func mantemAOrdemEscolhida() async throws {
        repository.result = .success([.fixture(base: .eur, target: .brl), .fixture(base: .usd, target: .brl)])
        let useCase = FetchWatchlistUseCase(repository: repository, currencies: [.usd, .eur], target: .brl)

        let quotes = try await useCase.execute()

        #expect(quotes.map(\.base) == [.usd, .eur])
    }
}
