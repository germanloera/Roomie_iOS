import Foundation

enum NetworkError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingError(Error)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return String(localized: "error.network.invalid_url")
        case .invalidResponse:
            return String(localized: "error.network.invalid_response")
        case .httpError(let statusCode):
            return String(localized: "error.network.http \(statusCode)")
        case .decodingError(let error):
            return String(localized: "error.network.decoding \(error.localizedDescription)")
        case .unknown(let error):
            return error.localizedDescription
        }
    }
}
