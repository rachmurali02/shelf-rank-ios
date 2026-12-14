import SwiftUI
import SwiftData

struct ListsView: View {
    @Query private var books: [Book]
    @Binding var status: ReadStatus
    var goAdd: () -> Void
    @State private var query = ""

    var body: some View {
        let ranking = Ranking(books)
        let list: [Book] = status == .read
            ? ranking.all
            : books.filter { $0.status == status }.sorted { $0.addedAt > $1.addedAt }
        let shown = query.isEmpty ? list : list.filter { Search.matches(query, $0.title + " " + $0.author) }

        NavigationStack {
            List {
                Picker("List", selection: $status) {
                    ForEach(ReadStatus.allCases) { s in
                        Text("\(s.label) \(count(s, ranking))").tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)

                ForEach(shown) { book in
                    NavigationLink(value: book) {
                        BookRow(book: book,
                                rank: status == .read ? ranking.position(book) : nil,
                                score: ranking.score(book))
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if list.isEmpty {
                    ContentUnavailableView {
                        Label(emptyTitle, systemImage: "books.vertical")
                    } description: {
                        Text(emptyText)
                    } actions: {
                        Button("Add a book", action: goAdd).buttonStyle(.borderedProminent)
                    }
                } else if shown.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, prompt: "Search \(status.label.lowercased())")
            .navigationTitle("My lists")
            .navigationDestination(for: Book.self) { BookDetailView(book: $0) }
            .toolbar {
                Button(action: goAdd) { Image(systemName: "plus") }
                    .accessibilityLabel("Add a book")
            }
        }
    }

    private func count(_ s: ReadStatus, _ r: Ranking) -> Int {
        s == .read ? r.all.count : books.filter { $0.status == s }.count
    }
    private var emptyTitle: String {
        switch status {
        case .read: return "Rank your first book"
        case .reading: return "Nothing on the go"
        case .want: return "Nothing saved yet"
        }
    }
    private var emptyText: String {
        status == .read
            ? "Add a book you've finished. Say how it was, then pick between pairs to find its place."
            : "Books you add as “\(status.label)” show up here."
    }
}
