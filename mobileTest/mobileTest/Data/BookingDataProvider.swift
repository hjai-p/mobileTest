import Combine
import Foundation

enum BookingLoadPhase: Equatable {
    case idle
    case loading
    case ready(source: DataSource)
    case failed(message: String, hasStaleData: Bool)
}

enum DataSource: Equatable {
    case cache
    case network
}

protocol BookingDataProviding: AnyObject {
    var phase: AnyPublisher<BookingLoadPhase, Never> { get }
    var booking: AnyPublisher<Booking?, Never> { get }
    var rows: AnyPublisher<[SegmentRow], Never> { get }

    func onScreenAppear()
    func refresh()
}

final class BookingDataProvider: BookingDataProviding {
    private let service: BookingFetching
    private let cache: BookingCaching
    private let cachePolicy: BookingCachePolicy

    private let phaseSubject = CurrentValueSubject<BookingLoadPhase, Never>(.idle)
    private let bookingSubject = CurrentValueSubject<Booking?, Never>(nil)

    private var loadTask: Task<Void, Never>?

    var phase: AnyPublisher<BookingLoadPhase, Never> {
        phaseSubject.eraseToAnyPublisher()
    }

    var booking: AnyPublisher<Booking?, Never> {
        bookingSubject.eraseToAnyPublisher()
    }

    var rows: AnyPublisher<[SegmentRow], Never> {
        booking
            .map { $0?.segmentRows ?? [] }
            .eraseToAnyPublisher()
    }

    init(
        service: BookingFetching = BookingService(),
        cache: BookingCaching = BookingCacheStore(),
        cachePolicy: BookingCachePolicy = .default
    ) {
        self.service = service
        self.cache = cache
        self.cachePolicy = cachePolicy
        hydrateFromDisk()
    }

    func onScreenAppear() {
        loadIfNeeded(forceRefresh: false)
    }

    func refresh() {
        loadIfNeeded(forceRefresh: true)
    }

    private func hydrateFromDisk() {
        guard let cached = cache.read() else { return }
        apply(booking: cached.booking, source: .cache)
        phaseSubject.send(.ready(source: .cache))
    }

    private func loadIfNeeded(forceRefresh: Bool) {
        loadTask?.cancel()

        let cached = cache.read()
        let freshness = cachePolicy.freshness(for: cached)

        if !forceRefresh, let cached = cached, freshness == .fresh {
            apply(booking: cached.booking, source: .cache)
            phaseSubject.send(.ready(source: .cache))
            logBooking(cached.booking, source: .cache)
            return
        }

        if let cached = cached {
            apply(booking: cached.booking, source: .cache)
            phaseSubject.send(.ready(source: .cache))
            logBooking(cached.booking, source: .cache)
        } else {
            phaseSubject.send(.loading)
        }

        loadTask = Task { [weak self] in
            await self?.fetchFromService()
        }
    }

    private func fetchFromService() async {
        do {
            let booking = try await service.fetchBooking()
            cache.write(booking)
            await MainActor.run {
                apply(booking: booking, source: .network)
                phaseSubject.send(.ready(source: .network))
                logBooking(booking, source: .network)
            }
        } catch let error as BookingDataError {
            await MainActor.run {
                handleFailure(error, hasCache: bookingSubject.value != nil)
            }
        } catch {
            await MainActor.run {
                handleFailure(.serviceFailed(underlying: error), hasCache: bookingSubject.value != nil)
            }
        }
    }

    private func apply(booking: Booking, source: DataSource) {
        bookingSubject.send(booking)
        _ = source
    }

    private func handleFailure(_ error: BookingDataError, hasCache: Bool) {
        let message = error.localizedDescription
        if hasCache {
            phaseSubject.send(.failed(message: message, hasStaleData: true))
        } else {
            phaseSubject.send(.failed(message: message, hasStaleData: false))
        }
    }

    private func logBooking(_ booking: Booking, source: DataSource) {
        let label = source == .cache ? "cache" : "network"
        print("[BookingDataProvider] source=\(label) data=\(booking)")
    }
}
