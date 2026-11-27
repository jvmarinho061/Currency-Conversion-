import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FetchQuotesUseCaseTests {
    let repository = QuoteRepositorySpy()

    @Test func pedeCotacaoContraTodasAsMoedasMenosABase() async throws {
        let useCase = FetchQuotesUseCase(repository: repository)

        _ = try await useCase.execute(base: .usd)

        #expect(repository.receivedBase == .usd)
        #expect(repository.receivedTargets == Currency.supported.filter { $0 != .usd })
    }

    @Test func ordenaOResultadoNaOrdemDasMoedasSuportadas() async throws {
        // O repositório devolve fora de ordem, como um dicionário de JSON faria.
        repository.result = .success([.fixture(target: .jpy), .fixture(target: .brl), .fixture(target: .eur)])
        let useCase = FetchQuotesUseCase(repository: repository)

        let quotes = try await useCase.execute(base: .usd)

        #expect(quotes.map(\.target) == [.brl, .eur, .jpy])
    }

    @Test func repassaOErroDoRepositorio() async {
        repository.result = .failure(NetworkError.httpStatus(500))
        let useCase = FetchQuotesUseCase(repository: repository)

        await #expect(throws: NetworkError.httpStatus(500)) {
            try await useCase.execute(base: .usd)
        }
    }
}
