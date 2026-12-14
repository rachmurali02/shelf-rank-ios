import Foundation

struct OLBook: Identifiable, Hashable, Decodable {
    let key: String
    let title: String
    let author_name: [String]?
    let first_publish_year: Int?
    let cover_i: Int?

    var id: String { key }
    var author: String { author_name?.first ?? "Unknown author" }
    var candidate: Candidate {
        Candidate(title: title, author: author, year: first_publish_year, coverID: cover_i, workKey: key)
    }
}

private struct OLResponse: Decodable { let docs: [OLBook] }

/// Book search and covers from Open Library (openlibrary.org), free and keyless.
enum OpenLibrary {
    static func coverURL(_ id: Int, size: String = "M") -> URL? {
        URL(string: "https://covers.openlibrary.org/b/id/\(id)-\(size).jpg")
    }

    static func search(_ q: String, limit: Int = 20) async throws -> [OLBook] {
        var c = URLComponents(string: "https://openlibrary.org/search.json")!
        c.queryItems = [
            URLQueryItem(name: "q", value: q),
            URLQueryItem(name: "fields", value: "key,title,author_name,first_publish_year,cover_i"),
            URLQueryItem(name: "limit", value: String(limit)),
        ]
        var req = URLRequest(url: c.url!)
        req.setValue("ShelfRank/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(OLResponse.self, from: data).docs
    }

    /// Plain search first; then finish the word being typed ("gats" → "gats*");
    /// then, if nothing matched, allow typos ("prisnor" → "prisnor~").
    static func smartSearch(_ text: String) async throws -> [OLBook] {
        let words = text.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        guard !words.isEmpty else { return [] }
        var results = try await search(words.joined(separator: " "))
        if results.count < 5, let last = words.last, last.count >= 2 {
            let q = (words.dropLast() + [last + "*"]).joined(separator: " ")
            if let more = try? await search(q) { results = merge(results, more) }
        }
        if results.isEmpty {
            let q = words.map { $0.count >= 4 ? $0 + "~" : $0 }.joined(separator: " ")
            if let fuzzy = try? await search(q) { results = fuzzy }
        }
        return results
    }

    private static func merge(_ a: [OLBook], _ b: [OLBook]) -> [OLBook] {
        var seen = Set(a.map(\.key))
        return a + b.filter { seen.insert($0.key).inserted }
    }
}
