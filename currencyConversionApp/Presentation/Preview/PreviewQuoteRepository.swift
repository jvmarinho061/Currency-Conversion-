#if DEBUG
import Foundation

/// Repositório falso, só para os Previews. Ele mostra a injeção de dependência
/// na prática: as telas rodam com dados inventados e sem acessar a rede.
///
/// Fica dentro de `#if DEBUG` para não ir para o app publicado.
struct PreviewQuoteRepository: CurrencyQuoteRepository, RateHistoryRepository {
    /// Valor aproximado de cada moeda em reais, só para gerar números plausíveis.
    private static let valueInBRL: [String: Decimal] = [
        "BRL": 1, "USD": 5.24, "EUR": 5.67, "GBP": 6.62, "JPY": 0.0346,
        "CAD": 3.68, "CHF": 6.27, "AUD": 3.48, "CNY": 0.72, "ARS": 0.0036, "BTC": 480_000,
    ]

    func latestQuotes(for pairs: [CurrencyPair]) async throws -> [CurrencyQuote] {
        pairs.enumerated().compactMap { index, pair in
            guard let base = Self.valueInBRL[pair.base.code], let target = Self.valueInBRL[pair.target.code] else {
                return nil
            }
            return CurrencyQuote(
                base: pair.base,
                target: pair.target,
                bid: base / target,
                percentChange: index.isMultiple(of: 2) ? 0.0032 : -0.0018,
                updatedAt: .now
            )
        }
    }

    /// Uma série que oscila em torno da cotação atual, igual em todo Preview.
    func dailyRates(for pair: CurrencyPair, count: Int) async throws -> [RatePoint] {
        guard let base = Self.valueInBRL[pair.base.code], let target = Self.valueInBRL[pair.target.code] else {
            return []
        }
        let current = base / target
        return (0..<count).map { index in
            let wave = Decimal(sin(Double(index) * 0.9) * 0.008 + Double(index - count) * 0.001)
            let date = Calendar.current.date(byAdding: .day, value: index - count + 1, to: .now) ?? .now
            return RatePoint(date: date, rate: current * (1 + wave))
        }
    }
}
#endif
