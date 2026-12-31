import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FetchExchangeRatesUseCaseTests {
    let repository = QuoteRepositorySpy()
    let usdBrl = CurrencyPair(base: .usd, target: .brl)

    @Test func pedeTodosOsParesNumaChamadaSemRepetir() async throws {
        let useCase = FetchExchangeRatesUseCase(repository: repository)
        let eurBrl = CurrencyPair(base: .eur, target: .brl)

        _ = try await useCase.execute(for: [usdBrl, usdBrl.reversed, eurBrl])

        #expect(repository.callCount == 1)
        #expect(repository.receivedPairs == [usdBrl, usdBrl.reversed, eurBrl, eurBrl.reversed])
    }

    @Test func usaODiretoOuCalculaPeloInversoDeCadaPar() async throws {
        repository.result = .success([
            .fixture(base: .usd, target: .brl, bid: 5),
            .fixture(base: .brl, target: .jpy, bid: 25),
        ])
        let useCase = FetchExchangeRatesUseCase(repository: repository)
        let jpyBrl = CurrencyPair(base: .jpy, target: .brl)

        let rates = try await useCase.execute(for: [usdBrl, jpyBrl])

        #expect(rates[usdBrl]?.rate == 5)
        #expect(rates[jpyBrl]?.rate == Decimal(string: "0.04"))
    }

    @Test func parSemCotacaoFicaDeForaSemDerrubarOsOutros() async throws {
        repository.result = .success([.fixture(base: .usd, target: .brl, bid: 5)])
        let useCase = FetchExchangeRatesUseCase(repository: repository)

        let rates = try await useCase.execute(for: [usdBrl, CurrencyPair(base: .btc, target: .jpy)])

        #expect(Set(rates.keys) == [usdBrl])
    }

    @Test func soMoedasIguaisNaoConsultamORepositorio() async throws {
        let useCase = FetchExchangeRatesUseCase(repository: repository)
        let pair = CurrencyPair(base: .eur, target: .eur)

        let rates = try await useCase.execute(for: [pair])

        #expect(rates[pair]?.rate == 1)
        #expect(repository.callCount == 0)
    }

    @Test func soTaxaVindaDeCotacaoTemHorario() async throws {
        repository.result = .success([
            .fixture(base: .usd, target: .brl, bid: 5),
            .fixture(base: .brl, target: .jpy, bid: 25),
        ])
        let useCase = FetchExchangeRatesUseCase(repository: repository)
        let inverted = CurrencyPair(base: .jpy, target: .brl)
        let sameCurrency = CurrencyPair(base: .eur, target: .eur)

        let rates = try await useCase.execute(for: [usdBrl, inverted, sameCurrency])

        let publishedAt = Date(timeIntervalSince1970: 0)  // a data do `fixture`
        #expect(rates[usdBrl]?.updatedAt == publishedAt)
        #expect(rates[inverted]?.updatedAt == publishedAt)
        let sameCurrencyRate = try #require(rates[sameCurrency])
        #expect(sameCurrencyRate.updatedAt == nil)
    }
}
