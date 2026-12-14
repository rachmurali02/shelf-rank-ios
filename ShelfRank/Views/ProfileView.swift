import SwiftUI
import SwiftData
import Charts

struct ProfileView: View {
    @Query private var books: [Book]
    var goAdd: () -> Void

    private struct Bin: Identifiable {
        let id: Int
        let count: Int
        var color: Color { id >= 7 ? Bucket.loved.color : id >= 3 ? Bucket.fine.color : Bucket.meh.color }
    }

    var body: some View {
        let r = Ranking(books)
        let year = Calendar.current.component(.year, from: .now)
        let thisYear = r.all.filter { b in
            b.finished.map { Calendar.current.component(.year, from: $0) == year } ?? false
        }.count
        let scores = r.all.compactMap { r.score($0) }
        let avg = scores.isEmpty ? nil : scores.reduce(0, +) / Double(scores.count)
        let bins = (0..<10).map { i in Bin(id: i, count: scores.filter { min(9, Int($0)) == i }.count) }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 0) {
                        stat(r.all.count, "Read")
                        stat(books.filter { $0.status == .reading }.count, "Reading")
                        stat(books.filter { $0.status == .want }.count, "Want to read")
                    }
                    .padding(.vertical, 12)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(.quaternary))

                    Text("\(thisYear) finished in \(String(year))" + (avg.map { " · average score " + String(format: "%.1f", $0) } ?? ""))
                        .foregroundStyle(.secondary)

                    if r.all.isEmpty {
                        ContentUnavailableView {
                            Label("Stats appear as you rank", systemImage: "chart.bar")
                        } description: {
                            Text("Your top books, score spread and more.")
                        } actions: {
                            Button("Rank a book", action: goAdd).buttonStyle(.borderedProminent)
                        }
                    } else {
                        Text("Your top books").font(.title3.bold())
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(Array(r.all.prefix(3))) { b in
                                NavigationLink(value: b) {
                                    CoverView(book: b, width: 100)
                                        .overlay(alignment: .topTrailing) {
                                            if let s = r.score(b), let k = b.bucket {
                                                ScoreCircle(score: s, bucket: k, size: 36)
                                                    .background(Circle().fill(Color(.systemBackground)))
                                                    .offset(x: 8, y: -8)
                                            }
                                        }
                                }
                            }
                        }
                        .padding(.top, 8)

                        Text("How you score").font(.title3.bold())
                        Chart(bins) { bin in
                            BarMark(x: .value("Score", String(bin.id)), y: .value("Books", bin.count))
                                .foregroundStyle(bin.color)
                        }
                        .frame(height: 160)

                        Text("How you felt").font(.title3.bold())
                        GeometryReader { g in
                            HStack(spacing: 0) {
                                ForEach(Bucket.allCases) { b in
                                    Rectangle().fill(b.color)
                                        .frame(width: g.size.width * CGFloat(r.ranked(b).count) / CGFloat(max(1, r.all.count)))
                                }
                            }
                        }
                        .frame(height: 12)
                        .clipShape(Capsule())
                        HStack(spacing: 14) {
                            ForEach(Bucket.allCases) { b in
                                Label { Text("\(b.label) \(r.ranked(b).count)") } icon: { Circle().fill(b.color).frame(width: 10) }
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }

                    ShareLink(item: Exporter.json(books), preview: SharePreview("My books")) {
                        Label("Export my books", systemImage: "square.and.arrow.up")
                    }
                    .disabled(books.isEmpty)

                    Text("Your books are stored on this iPhone. Book search and covers come from Open Library (openlibrary.org).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Profile")
            .navigationDestination(for: Book.self) { BookDetailView(book: $0) }
        }
    }

    private func stat(_ n: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(n)").font(.title2.weight(.heavy))
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
