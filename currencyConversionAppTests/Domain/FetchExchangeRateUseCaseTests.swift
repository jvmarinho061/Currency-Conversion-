import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FetchExchangeRateUseCaseTests {
    let repository = QuoteRepositorySpy()

    @Test func pedeOsDoisSentidosNumaChamadaSo() async throws {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let useCase = FetchExchangeRateUseCase(repository: repository)

        _ = try await useCase.execute(from: .usd, to: .brl)

        #expect(repository.callCount == 1)
        #expect(repository.receivedPairs == [
            CurrencyPair(base: .usd, target: .brl),
            CurrencyPair(base: .brl, target: .usd),
        ])
    }

    @Test func usaOParDiretoQuandoExiste() async throws {
        repository.result = .success([
            .fixture(base: .brl, target: .usd, bid: Decimal(string: "0.19")!),
            .fixture(base: .usd, target: .brl, bid: Decimal(string: "5.24")!),
        ])
        let useCase = FetchExchangeRateUseCase(repository: repository)

        let rate = try await useCase.execute(from: .usd, to: .brl)

        #expect(rate.rate == Decimal(string: "5.24"))
    }

    @Test func calculaPeloParInversoQuandoODiretoNaoExiste() async throws {
        repository.result = .success([.fixture(base: .brl, target: .usd, bid: Decimal(string: "0.2")!)])
        let useCase = FetchExchangeRateUseCase(repository: repository)

        let rate = try await useCase.execute(from: .usd, to: .brl)

        #expect(rate.from == .usd)
        #expect(rate.to == .brl)
        #expect(rate.rate == 5)  // 1 / 0,2
    }

    @Test func lancaIndisponivelQuandoNenhumSentidoExiste() async {
        repository.result = .success([])
        let useCase = FetchExchangeRateUseCase(repository: repository)

        await #expect(throws: ExchangeRateError.unavailable) {
            try await useCase.execute(from: .btc, to: .jpy)
        }
    }

    @Test func mesmaMoedaTemTaxaUmSemConsultarORepositorio() async throws {
        let useCase = FetchExchangeRateUseCase(repository: repository)

        let rate = try await useCase.execute(from: .eur, to: .eur)

        #expect(rate.rate == 1)
        #expect(repository.callCount == 0)
    }
}
