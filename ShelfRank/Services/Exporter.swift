import Foundation

private struct ExportBook: Codable {
    let title: String
    let author: String
    let year: Int?
    let status: String
    let feeling: String?
    let score: Double?
    let finished: String?
    let note: String
}

enum Exporter {
    static func json(_ books: [Book]) -> String {
        let ranking = Ranking(books)
        let day = DateFormatter()
        day.dateFormat = "yyyy-MM-dd"
        let items = books.sorted { (ranking.score($0) ?? -1) > (ranking.score($1) ?? -1) }.map {
            ExportBook(title: $0.title, author: $0.author, year: $0.year, status: $0.status.rawValue,
                       feeling: $0.bucket?.rawValue, score: ranking.score($0),
                       finished: $0.finished.map { day.string(from: $0) }, note: $0.note)
        }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? enc.encode(items)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }
}
