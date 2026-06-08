import Foundation

struct Booking: Codable, Equatable {
    let shipReference: String
    let shipToken: String
    let canIssueTicketChecking: Bool
    let expiryTime: String
    let duration: Int
    let segments: [Segment]
}

struct Segment: Codable, Equatable {
    let id: Int
    let originAndDestinationPair: OriginDestinationPair
}

struct OriginDestinationPair: Codable, Equatable {
    let destination: Port
    let destinationCity: String
    let origin: Port
    let originCity: String
}

struct Port: Codable, Equatable {
    let code: String
    let displayName: String
    let url: String
}

struct SegmentRow: Equatable {
    let id: Int
    let route: String
    let originCity: String
    let destinationCity: String

    init(segment: Segment) {
        id = segment.id
        let pair = segment.originAndDestinationPair
        originCity = pair.originCity
        destinationCity = pair.destinationCity
        route = "\(pair.origin.code) → \(pair.destination.code)"
    }
}

extension Booking {
    var segmentRows: [SegmentRow] {
        segments.map(SegmentRow.init)
    }

    var expiryDate: Date? {
        guard let timestamp = TimeInterval(expiryTime) else { return nil }
        return Date(timeIntervalSince1970: timestamp)
    }

    var isExpired: Bool {
        guard let expiryDate = expiryDate else { return true }
        return Date() >= expiryDate
    }
}
