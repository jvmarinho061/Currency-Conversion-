import Foundation

/// Um fechamento diário como a AwesomeAPI devolve em `/json/daily`.
///
/// Só o primeiro item do array traz `code`, `codein` e `name`; os demais
/// têm apenas os valores. Por isso declaramos só o que todos têm em comum.
struct DailyQuoteDTO: Decodable {
    let bid: String
    /// Segundos desde 1970 (Unix time).
    let timestamp: String
}

extension DailyQuoteDTO {
    func toDomain() throws -> RatePoint {
        guard
            let rate = Decimal(string: bid, locale: Locale(identifier: "en_US_POSIX")),
            let seconds = TimeInterval(timestamp)
        else {
            throw NetworkError.invalidResponse
        }
        return RatePoint(date: Date(timeIntervalSince1970: seconds), rate: rate)
    }
}
