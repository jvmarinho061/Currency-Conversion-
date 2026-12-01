import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct RateHistoryTests {
    // Valores escolhidos para as contas darem resultados exatos.
    let history = RateHistory(from: .usd, to: .brl, closes: [
        .fixture(day: 1, rate: 4),
        .fixture(day: 2, rate: 5),
        .fixture(day: 3, rate: 4),
        .fixture(day: 4, rate: 6),
    ])

    @Test func oUltimoFechamentoEOMaisRecente() {
        #expect(history.latest == .fixture(day: 4, rate: 6))
    }

    @Test func pegaOsPontosMaisRecentesEmOrdemCronologica() {
        #expect(history.points(last: 3).map(\.rate) == [5, 4, 6])
        #expect(history.points(last: 10).count == 4)
    }

    @Test func calculaAVariacaoDoPeriodoPeloPrimeiroPontoDaJanela() {
        // De 5 para 6: +20%.
        #expect(history.change(overLast: 3) == Decimal(string: "0.2"))
        // De 4 para 6: +50%.
        #expect(history.change(overLast: 4) == Decimal(string: "0.5"))
    }

    @Test func semDoisPontosNaoHaVariacao() {
        #expect(history.change(overLast: 1) == nil)
    }

    @Test func calculaAVariacaoDeCadaDiaEmRelacaoAoAnterior() {
        // 4→5: +25%, 5→4: −20%, 4→6: +50%. O primeiro fechamento é só a base.
        #expect(history.dailyChanges == [
            RateChange(date: RatePoint.fixture(day: 2, rate: 0).date, change: Decimal(string: "0.25")!),
            RateChange(date: RatePoint.fixture(day: 3, rate: 0).date, change: Decimal(string: "-0.2")!),
            RateChange(date: RatePoint.fixture(day: 4, rate: 0).date, change: Decimal(string: "0.5")!),
        ])
    }
}
