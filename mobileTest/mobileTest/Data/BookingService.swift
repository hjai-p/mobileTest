import Foundation

protocol BookingFetching {
    func fetchBooking() async throws -> Booking
}

final class BookingService: BookingFetching {
    private let decoder = JSONDecoder()
    private let fileName: String
    private let simulatedDelay: TimeInterval

    init(fileName: String = "booking", simulatedDelay: TimeInterval = 0.35) {
        self.fileName = fileName
        self.simulatedDelay = simulatedDelay
    }

    func fetchBooking() async throws -> Booking {
        try await Task.sleep(nanoseconds: UInt64(simulatedDelay * 1_000_000_000))
        let booking = try loadFromBundle()
        if booking.isExpired {
            throw BookingDataError.bookingExpired
        }
        return booking
    }

    private func loadFromBundle() throws -> Booking {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "json") else {
            throw BookingDataError.missingMockFile
        }
        let data = try Data(contentsOf: url)
        do {
            return try decoder.decode(Booking.self, from: data)
        } catch {
            throw BookingDataError.decodeFailed
        }
    }
}
