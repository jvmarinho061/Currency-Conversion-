import Foundation

enum NetworkError: Error, Equatable {
    case invalidResponse
    case httpStatus(Int)
}
