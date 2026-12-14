import SwiftUI
import SwiftData

/// How was it? → which do you prefer? (binary search) → result.
struct RankFlowView: View {
    let draft: RankDraft
    var onFinish: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var books: [Book]

    private enum Step { case feel, compare, result }
    private enum Choice { case new, old, tie, skip }

    @State private var step: Step = .feel
    @State private var bucket: Bucket?
    @State private var others: [Book] = []
    @State private var lo = 0
    @State private var hi = 0
    @State private var history: [[Int]] = []
    @State private var totalSteps = 1
    @State private var placed: Book?

    private var title: String { draft.existing?.title ?? draft.candidate?.title ?? "" }
    private var author: String { draft.existing?.author ?? draft.candidate?.author ?? "" }
    private var coverID: Int? { draft.existing?.coverID ?? draft.candidate?.coverID }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .feel: feelView
                case .compare: compareView
                case .result:
                    if let placed {
                        RankResultView(book: placed) { finish() }
                    }
                }
            }
            .padding()
            .navigationTitle(step == .result ? "Ranked" : "Rank")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step != .result {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Step 1

    private var feelView: some View {
        VStack(spacing: 16) {
            CoverView(title: title, author: author, coverID: coverID, width: 120)
                .padding(.top, 8)
            Text("How was it?").font(.largeTitle.bold())
            Text("\(title) · \(author)").foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack(alignment: .top) {
                ForEach(Bucket.allCases) { b in
                    Button { choose(b) } label: {
                        VStack(spacing: 10) {
                            Circle().fill(b.color).frame(width: 48, height: 48)
                                .padding(10)
                                .overlay(Circle().stroke(b.color, lineWidth: 4))
                            Text(b.label).font(.subheadline.bold()).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 12)
            Spacer()
        }
    }

    private func choose(_ b: Bucket) {
        bucket = b
        others = Ranking(books).ranked(b).filter { $0.id != draft.existing?.id }
        lo = 0
        hi = others.count
        history = []
        totalSteps = max(1, Int(ceil(log2(Double(others.count + 1)))))
        if others.isEmpty { place() } else { step = .compare }
    }

    // MARK: Step 2

    @ViewBuilder
    private var compareView: some View {
        if lo < hi, (lo + hi) / 2 < others.count {
            let other = others[(lo + hi) / 2]
            let otherScore = Ranking(books).score(other)
            VStack(spacing: 14) {
                ProgressView(value: Double(min(history.count, totalSteps)), total: Double(totalSteps))
                Text("Which do you prefer?").font(.title.bold())
                Text("Tap the one you liked more").foregroundStyle(.secondary)
                Spacer(minLength: 0)
                choiceCard(title: title, author: author, coverID: coverID, score: nil, bucket: nil) { pick(.new) }
                Text("or").font(.headline).foregroundStyle(.secondary)
                choiceCard(title: other.title, author: other.author, coverID: other.coverID,
                           score: otherScore, bucket: other.bucket) { pick(.old) }
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Button { undo() } label: { Text("Undo").frame(maxWidth: .infinity) }
                        .disabled(history.isEmpty)
                    Button { pick(.tie) } label: { Text("Too tough").frame(maxWidth: .infinity) }
                    Button { pick(.skip) } label: { Text("Skip").frame(maxWidth: .infinity) }
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .sensoryFeedback(.selection, trigger: history.count)
        }
    }

    private func choiceCard(title: String, author: String, coverID: Int?, score: Double?, bucket: Bucket?,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                CoverView(title: title, author: author, coverID: coverID, width: 76)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.bold()).lineLimit(3)
                    Text(author).foregroundStyle(.secondary)
                    if let score, let bucket { ScoreCircle(score: score, bucket: bucket, size: 38) }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 18).stroke(.quaternary, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private func pick(_ c: Choice) {
        history.append([lo, hi])
        let mid = (lo + hi) / 2
        switch c {
        case .new: hi = mid
        case .old: lo = mid + 1
        case .tie: lo = mid; hi = mid
        case .skip: lo = mid + 1; hi = mid + 1   // can't compare these two: settle just below
        }
        if lo >= hi { place() }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        lo = last[0]
        hi = last[1]
    }

    private func place() {
        guard let bucket else { return }
        let order = Ranking.order(at: lo, in: others)
        let book: Book
        if let e = draft.existing {
            book = e
        } else if let c = draft.candidate {
            book = Book(title: c.title, author: c.author, year: c.year, coverID: c.coverID,
                        workKey: c.workKey, status: .read)
            context.insert(book)
        } else {
            return
        }
        book.status = .read
        book.bucket = bucket
        book.order = order
        book.rankedAt = .now
        if book.finished == nil { book.finished = draft.finished }
        try? context.save()
        placed = book
        step = .result
    }

    private func finish() {
        dismiss()
        if let onFinish {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onFinish() }
        }
    }
}

// MARK: Step 3

private struct RankResultView: View {
    @Bindable var book: Book
    var done: () -> Void
    @Query private var books: [Book]
    @State private var shown = false

    var body: some View {
        let r = Ranking(books)
        ScrollView {
            VStack(spacing: 12) {
                CoverView(book: book, width: 130)
                if let s = r.score(book), let b = book.bucket {
                    ScoreCircle(score: s, bucket: b, size: 96)
                        .scaleEffect(shown ? 1 : 0.4)
                        .opacity(shown ? 1 : 0)
                    Text(book.title).font(.title2.bold()).multilineTextAlignment(.center)
                    Text("#\(r.position(book) ?? 0) of \(r.all.count) books you've read · \(b.label)")
                        .foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Notes").font(.subheadline.bold())
                    TextField("What stayed with you?", text: $book.note, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(12)
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
                    DatePicker("Finished on",
                               selection: Binding(get: { book.finished ?? .now }, set: { book.finished = $0 }),
                               in: ...Date.now, displayedComponents: .date)
                        .padding(.top, 8)
                }
                .padding(.top, 12)
                Button(action: done) {
                    Text("Done").bold().frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 16)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.5)) { shown = true }
        }
    }
}
