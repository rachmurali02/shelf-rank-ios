import SwiftUI
import SwiftData

struct BookDetailView: View {
    @Bindable var book: Book
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var books: [Book]
    @State private var draft: RankDraft?
    @State private var confirmRemove = false
    @State private var removing = false

    var body: some View {
        let r = Ranking(books)
        Form {
            if !removing {
                Section {
                    HStack(alignment: .bottom, spacing: 16) {
                        CoverView(book: book, width: 110)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title).font(.title2.bold()).fontDesign(.serif)
                            Text(book.author).foregroundStyle(.secondary)
                            if let y = book.year { Text(String(y)).foregroundStyle(.secondary) }
                        }
                    }
                    .padding(.vertical, 6)
                }

                if book.status == .read, let s = r.score(book), let b = book.bucket {
                    Section {
                        HStack(spacing: 14) {
                            ScoreCircle(score: s, bucket: b, size: 56)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("#\(r.position(book) ?? 0) of \(r.all.count) on your list").font(.headline)
                                Text(b.label).foregroundStyle(.secondary)
                            }
                        }
                        DatePicker("Finished on",
                                   selection: Binding(get: { book.finished ?? .now }, set: { book.finished = $0 }),
                                   in: ...Date.now, displayedComponents: .date)
                    }
                } else {
                    Section {
                        LabeledContent("List", value: book.status.label)
                        LabeledContent("Added", value: book.addedAt.formatted(date: .abbreviated, time: .omitted))
                    }
                }

                Section("Notes") {
                    TextField("What stayed with you?", text: $book.note, axis: .vertical)
                        .lineLimit(3...8)
                }

                Section {
                    if book.status == .read {
                        Button("Re-rank") { draft = RankDraft(existing: book) }
                    } else {
                        Button("I finished it — rank it") { draft = RankDraft(existing: book) }
                    }
                    if book.status == .want {
                        Button("Start reading") {
                            book.status = .reading
                            book.startedAt = .now
                        }
                    }
                    if book.status != .want {
                        Button("Move to Want to read") {
                            book.status = .want
                            book.bucket = nil
                        }
                    }
                    Button("Remove from my books", role: .destructive) { confirmRemove = true }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $draft) { d in RankFlowView(draft: d) }
        .confirmationDialog("Remove “\(book.title)”?", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                removing = true
                let doomed = book
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    context.delete(doomed)
                    try? context.save()
                }
            }
        }
    }
}
