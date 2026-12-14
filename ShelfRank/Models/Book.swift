import Foundation
import SwiftData

enum ReadStatus: String, Codable, CaseIterable, Identifiable {
    case read, reading, want

    var id: String { rawValue }

    var label: String {
        switch self {
        case .read: return "Read"
        case .reading: return "Reading"
        case .want: return "Want to read"
        }
    }
}

/// How the reader felt about a finished book. Each feeling owns a band of scores.
enum Bucket: String, Codable, CaseIterable, Identifiable {
    case loved, fine, meh

    var id: String { rawValue }

    var label: String {
        switch self {
        case .loved: return "I liked it"
        case .fine: return "It was fine"
        case .meh: return "I didn't like it"
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .loved: return 6.7...10
        case .fine: return 3.4...6.7
        case .meh: return 0...3.4
        }
    }
}

@Model
final class Book {
    var id: UUID = UUID()
    var title: String = ""
    var author: String = ""
    var year: Int?
    var coverID: Int?
    var workKey: String?
    var statusRaw: String = ReadStatus.want.rawValue
    var bucketRaw: String?
    /// Higher is better, compared only within the same bucket.
    var order: Double = 0
    var note: String = ""
    var finished: Date?
    var addedAt: Date = Date()
    var startedAt: Date?
    var rankedAt: Date?

    init(title: String, author: String, year: Int? = nil, coverID: Int? = nil, workKey: String? = nil, status: ReadStatus) {
        self.title = title
        self.author = author
        self.year = year
        self.coverID = coverID
        self.workKey = workKey
        self.statusRaw = status.rawValue
    }

    var status: ReadStatus {
        get { ReadStatus(rawValue: statusRaw) ?? .want }
        set { statusRaw = newValue.rawValue }
    }

    var bucket: Bucket? {
        get { bucketRaw.flatMap { Bucket(rawValue: $0) } }
        set { bucketRaw = newValue?.rawValue }
    }
}

/// A book found in search (or typed by hand) that is not saved yet.
struct Candidate: Hashable {
    var title: String
    var author: String
    var year: Int?
    var coverID: Int?
    var workKey: String?
}
