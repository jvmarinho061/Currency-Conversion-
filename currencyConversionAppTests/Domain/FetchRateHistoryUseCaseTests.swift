import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct FetchRateHistoryUseCaseTests {
    let repository = RateHistoryRepositorySpy()
    let usdBrl = CurrencyPair(base: .usd, target: .brl)

    @Test func usaOParDiretoQuandoExiste() async throws {
        repository.pointsByPair[usdBrl] = [.fixture(day: 1, rate: 5), .fixture(day: 2, rate: 6)]
        let useCase = FetchRateHistoryUseCase(repository: repository)

        let history = try await useCase.execute(from: .usd, to: .brl, closes: 8)

        #expect(history.from == .usd)
        #expect(history.to == .brl)
        #expect(history.closes.map(\.rate) == [5, 6])
        #expect(repository.requests == [.init(pair: usdBrl, count: 8)])
    }

    @Test func inverteOParQuandoSoOContrarioExiste() async throws {
        repository.pointsByPair[usdBrl.reversed] = [
            .fixture(day: 1, rate: Decimal(string: "0.2")!),
            .fixture(day: 2, rate: Decimal(string: "0.25")!),
        ]
        let useCase = FetchRateHistoryUseCase(repository: repository)

        let history = try await useCase.execute(from: .usd, to: .brl, closes: 8)

        // 1 / 0,2 = 5 e 1 / 0,25 = 4.
        #expect(history.closes.map(\.rate) == [5, 4])
        #expect(repository.requests.map(\.pair) == [usdBrl, usdBrl.reversed])
    }

    @Test func lancaIndisponivelQuandoNenhumSentidoExiste() async {
        let useCase = FetchRateHistoryUseCase(repository: repository)

        await #expect(throws: ExchangeRateError.unavailable) {
            try await useCase.execute(from: .btc, to: .jpy, closes: 8)
        }
    }

    @Test func umPontoSoNaoFormaUmGrafico() async {
        repository.pointsByPair[usdBrl] = [.fixture(day: 1, rate: 5)]
        let useCase = FetchRateHistoryUseCase(repository: repository)

        await #expect(throws: ExchangeRateError.unavailable) {
            try await useCase.execute(from: .usd, to: .brl, closes: 8)
        }
    }

    @Test func moedasIguaisNaoConsultamORepositorio() async {
        let useCase = FetchRateHistoryUseCase(repository: repository)

        await #expect(throws: ExchangeRateError.unavailable) {
            try await useCase.execute(from: .eur, to: .eur, closes: 8)
        }
        #expect(repository.requests.isEmpty)
    }
}
