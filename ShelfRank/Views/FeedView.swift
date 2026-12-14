import SwiftUI
import SwiftData

struct FeedView: View {
    @Query private var books: [Book]
    var goAdd: () -> Void

    private struct Event: Identifiable {
        let book: Book
        let verb: String
        let date: Date
        var id: UUID { book.id }
    }

    var body: some View {
        let ranking = Ranking(books)
        let events: [Event] = books.map { b in
            switch b.status {
            case .read: return Event(book: b, verb: "ranked", date: b.rankedAt ?? b.addedAt)
            case .reading: return Event(book: b, verb: "started reading", date: b.startedAt ?? b.addedAt)
            case .want: return Event(book: b, verb: "wants to read", date: b.addedAt)
            }
        }.sorted { $0.date > $1.date }

        NavigationStack {
            List(events) { e in
                NavigationLink(value: e.book) {
                    VStack(alignment: .leading, spacing: 8) {
                        (Text("You ").bold() + Text(e.verb + " ") + Text(e.book.title).bold())
                        HStack(spacing: 12) {
                            CoverView(book: e.book)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.book.title).font(.headline).lineLimit(2)
                                Text(e.book.author).font(.subheadline).foregroundStyle(.secondary)
                                if let p = ranking.position(e.book) {
                                    Text("#\(p) on your list").font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 8)
                            if let s = ranking.score(e.book), let b = e.book.bucket {
                                ScoreCircle(score: s, bucket: b)
                            }
                        }
                        .padding(10)
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
                        if !e.book.note.isEmpty {
                            Text("“\(e.book.note)”").font(.subheadline).italic().foregroundStyle(.secondary)
                        }
                        Text(e.date, format: .relative(presentation: .named))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
            .listStyle(.plain)
            .overlay {
                if events.isEmpty {
                    ContentUnavailableView {
                        Label("Your reading life, in one feed", systemImage: "book")
                    } description: {
                        Text("Everything you rank, start or save shows up here.")
                    } actions: {
                        Button("Add a book", action: goAdd).buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Feed")
            .navigationDestination(for: Book.self) { BookDetailView(book: $0) }
        }
    }
}
