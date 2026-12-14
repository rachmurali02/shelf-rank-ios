import Foundation

/// Scores and positions for every ranked book, worked out once per render.
struct Ranking {
    /// Ranked books, best first.
    let all: [Book]
    private let scores: [UUID: Double]
    private let positions: [UUID: Int]

    init(_ books: [Book]) {
        var all: [Book] = []
        var scores: [UUID: Double] = [:]
        for bucket in Bucket.allCases {
            let list = books
                .filter { $0.status == .read && $0.bucket == bucket }
                .sorted { $0.order > $1.order }
            let n = Double(list.count)
            let lo = bucket.range.lowerBound, hi = bucket.range.upperBound
            for (i, book) in list.enumerated() {
                // The top book of a bucket gets its ceiling; a lone book sits mid-band.
                let raw = lo + (hi - lo) * (n - Double(i)) / (list.count > 1 ? n : 2)
                scores[book.id] = (raw * 10).rounded() / 10
            }
            all += list
        }
        self.all = all
        self.scores = scores
        var positions: [UUID: Int] = [:]
        for (i, book) in all.enumerated() { positions[book.id] = i + 1 }
        self.positions = positions
    }

    func ranked(_ bucket: Bucket) -> [Book] { all.filter { $0.bucket == bucket } }
    func score(_ book: Book) -> Double? { scores[book.id] }
    func position(_ book: Book) -> Int? { positions[book.id] }

    /// An order value that places a book at `index` in `list` (sorted best first).
    static func order(at index: Int, in list: [Book]) -> Double {
        let above = index > 0 && index - 1 < list.count ? list[index - 1] : nil
        let below = index < list.count ? list[index] : nil
        switch (above, below) {
        case (nil, nil): return 0
        case (nil, let b?): return b.order + 1
        case (let a?, nil): return a.order - 1
        case (let a?, let b?): return (a.order + b.order) / 2
        }
    }
}

enum Search {
    static func norm(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Every word typed must start a word of the text.
    static func matches(_ query: String, _ text: String) -> Bool {
        let words = norm(text).split(separator: " ")
        let tokens = norm(query).split(separator: " ")
        guard !tokens.isEmpty else { return true }
        return tokens.allSatisfy { t in words.contains { $0.hasPrefix(t) } }
    }

    static func sameBook(_ book: Book, _ c: Candidate) -> Bool {
        if let k = c.workKey, book.workKey == k { return true }
        return norm(book.title) == norm(c.title) && norm(book.author) == norm(c.author)
    }
}

struct RankDraft: Identifiable {
    let id = UUID()
    var existing: Book?
    var candidate: Candidate?
    var finished: Date = .now
}
