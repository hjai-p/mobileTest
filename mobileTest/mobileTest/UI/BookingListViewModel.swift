import Combine
import Foundation

final class BookingListViewModel {
    private let provider: BookingDataProviding
    private var cancellables = Set<AnyCancellable>()

    @Published private(set) var rows: [SegmentRow] = []
    @Published private(set) var statusText: String?
    @Published private(set) var isLoading = false

    init(provider: BookingDataProviding) {
        self.provider = provider
        bind()
    }

    func viewWillAppear() {
        provider.onScreenAppear()
    }

    func refresh() {
        provider.refresh()
    }

    private func bind() {
        provider.rows
            .receive(on: DispatchQueue.main)
            .sink { [weak self] rows in
                self?.rows = rows
            }
            .store(in: &cancellables)

        provider.phase
            .receive(on: DispatchQueue.main)
            .sink { [weak self] phase in
                self?.apply(phase: phase)
            }
            .store(in: &cancellables)

        provider.booking
            .receive(on: DispatchQueue.main)
            .sink { booking in
                guard let booking = booking else { return }
                print("[BookingList] segments count=\(booking.segments.count) ref=\(booking.shipReference)")
            }
            .store(in: &cancellables)
    }

    private func apply(phase: BookingLoadPhase) {
        switch phase {
        case .idle:
            isLoading = false
            statusText = nil
        case .loading:
            isLoading = true
            statusText = nil
        case .ready(let source):
            isLoading = false
            statusText = source == .cache ? "Cached" : "Updated"
        case .failed(let message, let hasStaleData):
            isLoading = false
            if hasStaleData {
                statusText = "Refresh failed: \(message)"
            } else {
                statusText = message
            }
        }
    }
}
