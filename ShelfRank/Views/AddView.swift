import SwiftUI
import SwiftData

enum AddRoute: Hashable {
    case pick(Candidate)
    case manual(String)
}

struct AddView: View {
    @Query private var books: [Book]
    var onAdded: (ReadStatus) -> Void

    @State private var query = ""
    @State private var results: [OLBook] = []
    @State private var loading = false
    @State private var failed = false
    @State private var path = NavigationPath()

    var body: some View {
        let ranking = Ranking(books)
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let mine = text.isEmpty ? [] : Array(books.filter { Search.matches(text, $0.title + " " + $0.author) }.prefix(5))

        NavigationStack(path: $path) {
            List {
                if text.isEmpty {
                    Section {
                        Label("Search by title or author. A few letters is enough, and small typos are fine.",
                              systemImage: "magnifyingglass")
                            .foregroundStyle(.secondary)
                    }
                }
                if !mine.isEmpty {
                    Section("On your shelf") {
                        ForEach(mine) { b in
                            NavigationLink(value: b) { BookRow(book: b, score: ranking.score(b)) }
                        }
                    }
                }
                if !text.isEmpty {
                    Section("Books") {
                        if loading && results.isEmpty {
                            HStack(spacing: 10) { ProgressView(); Text("Searching…").foregroundStyle(.secondary) }
                        } else if failed {
                            Text("Couldn't reach the book search. Check your connection and try again.")
                                .foregroundStyle(.secondary)
                        } else if results.isEmpty && !loading {
                            Text("No books found.").foregroundStyle(.secondary)
                        }
                        ForEach(results) { r in
                            let c = r.candidate
                            if let have = books.first(where: { Search.sameBook($0, c) }) {
                                NavigationLink(value: have) { BookRow(book: have, score: ranking.score(have)) }
                            } else {
                                NavigationLink(value: AddRoute.pick(c)) { ResultRow(candidate: c) }
                            }
                        }
                    }
                    Section {
                        NavigationLink(value: AddRoute.manual(text)) {
                            Label("Add “\(text)” by hand", systemImage: "square.and.pencil")
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Title or author")
            .autocorrectionDisabled()
            .task(id: query) { await search() }
            .navigationTitle("Add a book")
            .navigationDestination(for: Book.self) { BookDetailView(book: $0) }
            .navigationDestination(for: AddRoute.self) { route in
                switch route {
                case .pick(let c): AddBookView(candidate: c, done: finish)
                case .manual(let t): ManualAddView(title: t)
                }
            }
        }
    }

    private func finish(_ status: ReadStatus) {
        path = NavigationPath()
        query = ""
        results = []
        onAdded(status)
    }

    private func search() async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else { results = []; failed = false; loading = false; return }
        do { try await Task.sleep(for: .milliseconds(300)) } catch { return }   // wait for typing to pause
        loading = true
        failed = false
        do {
            let found = try await OpenLibrary.smartSearch(q)
            if !Task.isCancelled { results = found }
        } catch {
            if !Task.isCancelled { failed = true }
        }
        if !Task.isCancelled { loading = false }
    }
}

private struct ResultRow: View {
    let candidate: Candidate
    var body: some View {
        HStack(spacing: 12) {
            CoverView(candidate: candidate)
            VStack(alignment: .leading, spacing: 2) {
                Text(candidate.title).font(.headline).lineLimit(2)
                Text(candidate.author + (candidate.year.map { " · " + String($0) } ?? ""))
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            Image(systemName: "plus.circle").font(.title3).foregroundStyle(.tint)
        }
        .padding(.vertical, 4)
    }
}

struct ManualAddView: View {
    @State var title: String
    @State private var author = ""

    var body: some View {
        Form {
            Section {
                TextField("Title", text: $title)
                TextField("Author", text: $author)
            }
            Section {
                NavigationLink(value: AddRoute.pick(Candidate(
                    title: title.trimmingCharacters(in: .whitespaces),
                    author: author.trimmingCharacters(in: .whitespaces).isEmpty ? "Unknown author" : author.trimmingCharacters(in: .whitespaces)))) {
                    Text("Next").bold()
                }
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .navigationTitle("Add by hand")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddBookView: View {
    let candidate: Candidate
    let done: (ReadStatus) -> Void

    @Environment(\.modelContext) private var context
    @State private var status: ReadStatus = .read
    @State private var finished = Date.now
    @State private var draft: RankDraft?

    var body: some View {
        Form {
            Section {
                HStack(alignment: .bottom, spacing: 16) {
                    CoverView(candidate: candidate, width: 110)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(candidate.title).font(.title2.bold()).fontDesign(.serif)
                        Text(candidate.author).foregroundStyle(.secondary)
                        if let y = candidate.year { Text(String(y)).foregroundStyle(.secondary) }
                    }
                }
                .padding(.vertical, 6)
            }
            Section("Where is it?") {
                Picker("Status", selection: $status) {
                    ForEach(ReadStatus.allCases) { s in Text(s == .read ? "Finished" : s.label).tag(s) }
                }
                .pickerStyle(.segmented)
                if status == .read {
                    DatePicker("Finished on", selection: $finished, in: ...Date.now, displayedComponents: .date)
                }
            }
            Section {
                Button(action: save) {
                    Text(status == .read ? "Rank it" : "Save").bold().frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("Add a book")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $draft) { d in
            RankFlowView(draft: d, onFinish: { done(.read) })
        }
    }

    private func save() {
        if status == .read {
            draft = RankDraft(candidate: candidate, finished: finished)
            return
        }
        let b = Book(title: candidate.title, author: candidate.author, year: candidate.year,
                     coverID: candidate.coverID, workKey: candidate.workKey, status: status)
        if status == .reading { b.startedAt = .now }
        context.insert(b)
        try? context.save()
        done(status)
    }
}
