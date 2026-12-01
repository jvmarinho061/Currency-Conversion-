import Foundation

enum AwesomeAPIEndpoint {
    case availablePairs
    case latestQuotes(pairs: [String])
    case daily(pair: String, count: Int)

    private static let baseURL = URL(string: "https://economia.awesomeapi.com.br")!

    var url: URL {
        switch self {
        case .availablePairs:
            Self.baseURL.appending(path: "json/available")
        case .latestQuotes(let pairs):
            Self.baseURL.appending(path: "json/last/\(pairs.joined(separator: ","))")
        case .daily(let pair, let count):
            Self.baseURL.appending(path: "json/daily/\(pair)/\(count)")
        }
    }
}
