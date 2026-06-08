import Foundation

struct CachedBooking: Codable {
    let booking: Booking
    let savedAt: Date
}

protocol BookingCaching {
    func read() -> CachedBooking?
    func write(_ booking: Booking)
    func clear()
}

final class BookingCacheStore: BookingCaching {
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "booking.cache") {
        self.defaults = defaults
        self.key = key
    }

    func read() -> CachedBooking? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(CachedBooking.self, from: data)
    }

    func write(_ booking: Booking) {
        let payload = CachedBooking(booking: booking, savedAt: Date())
        guard let data = try? JSONEncoder().encode(payload) else { return }
        defaults.set(data, forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}

enum CacheFreshness {
    case fresh
    case stale
    case empty
}

struct BookingCachePolicy {
    let ttl: TimeInterval

    static let `default` = BookingCachePolicy(ttl: 30)

    func freshness(for cached: CachedBooking?, now: Date = Date()) -> CacheFreshness {
        guard let cached = cached else { return .empty }
        let age = now.timeIntervalSince(cached.savedAt)
        return age <= ttl ? .fresh : .stale
    }
}
