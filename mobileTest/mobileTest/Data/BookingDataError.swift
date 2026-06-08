import Foundation

enum BookingDataError: Error, LocalizedError {
    case missingMockFile
    case decodeFailed
    case bookingExpired
    case cacheUnavailable
    case serviceFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .missingMockFile:
            return "Mock booking file not found."
        case .decodeFailed:
            return "Failed to decode booking data."
        case .bookingExpired:
            return "Booking has expired."
        case .cacheUnavailable:
            return "No cached booking available."
        case .serviceFailed(let underlying):
            return underlying.localizedDescription
        }
    }
}
