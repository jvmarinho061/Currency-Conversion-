import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct ExchangeRateTests {
    @Test func converteMultiplicandoPelaTaxa() {
        let rate = ExchangeRate(from: .usd, to: .brl, rate: Decimal(string: "5.24")!, updatedAt: .now)

        #expect(rate.convert(1000) == 5240)
        #expect(rate.convert(0) == 0)
    }
}
