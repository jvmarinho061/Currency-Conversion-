import Foundation

/// Uma cotação no formato em que a AwesomeAPI a devolve em json.
/// DTO espelha o JSON, não o domínio. A API manda todos
/// Declaramos só os campos usados; o `Decodable` ignora o resto.
struct QuoteDTO: Decodable {
    let code: String
    let codein: String
    let bid: String
    let pctChange: String
    let timestamp: String
}

extension QuoteDTO {
    /// Converte para a entidade de domínio. Um valor que não seja número vira erro,
    /// em vez de ser descartado em silêncio.
    func toDomain(base: Currency, target: Currency) throws -> CurrencyQuote {
        guard
            let bid = Self.decimal(from: bid),
            let pctChange = Self.decimal(from: pctChange),
            let seconds = TimeInterval(timestamp)
        else {
            throw NetworkError.invalidResponse
        }

        return CurrencyQuote(
            base: base,
            target: target,
            bid: bid,
            percentChange: pctChange / 100,
            updatedAt: Date(timeIntervalSince1970: seconds)
        )
    }

    private static func decimal(from text: String) -> Decimal? {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}
