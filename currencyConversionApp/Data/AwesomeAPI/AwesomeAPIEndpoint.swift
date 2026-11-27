import Foundation

enum AwesomeAPIEndpoint {
    case availablePairs
    case latestQuotes(pairs: [String])

    private static let baseURL = URL(string: "https://economia.awesomeapi.com.br")!

    var url: URL {
        switch self {
        case .availablePairs:
            Self.baseURL.appending(path: "json/available")
        case .latestQuotes(let pairs):
            Self.baseURL.appending(path: "json/last/\(pairs.joined(separator: ","))")
        }
    }
}
