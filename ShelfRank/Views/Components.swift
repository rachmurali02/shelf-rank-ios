import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

extension Bucket {
    var color: Color {
        switch self {
        case .loved: return Color(hex: 0x15A06B)
        case .fine: return Color(hex: 0xE5A50D)
        case .meh: return Color(hex: 0xE0463A)
        }
    }
}

enum CoverPalette {
    static let colors: [UInt32] = [0xC2410C, 0x0F766E, 0x1D4ED8, 0x9D174D, 0x4D7C0F, 0x7C3AED, 0xB45309,
                                   0x0E7490, 0xBE123C, 0x334155, 0xA16207, 0x15803D, 0x6D28D9, 0xB91C1C]
    static func color(for key: String) -> Color {
        var h: UInt32 = 0
        for u in key.utf16 { h = h &* 31 &+ UInt32(u) }
        return Color(hex: colors[Int(h % UInt32(colors.count))])
    }
}

/// The book's Open Library cover when there is one, over a drawn cover in the book's own colour.
struct CoverView: View {
    let title: String
    let author: String
    var coverID: Int? = nil
    var width: CGFloat = 44

    var body: some View {
        ZStack {
            CoverPalette.color(for: title + author)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: max(7, width * 0.13), weight: .semibold, design: .serif))
                    .lineLimit(5)
                Spacer(minLength: 0)
                if width >= 90 {
                    Text(author).font(.system(size: width * 0.085)).lineLimit(2).opacity(0.9)
                }
            }
            .foregroundStyle(.white)
            .padding(width * 0.09)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if let id = coverID, let url = OpenLibrary.coverURL(id, size: width > 80 ? "L" : "M") {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Color.clear
                    }
                }
                .frame(width: width, height: width * 1.5)
            }
        }
        .frame(width: width, height: width * 1.5)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 2,
                                          bottomTrailingRadius: width * 0.08, topTrailingRadius: width * 0.08))
        .shadow(color: .black.opacity(0.15), radius: 3, y: 2)
        .accessibilityHidden(true)
    }
}

extension CoverView {
    init(book: Book, width: CGFloat = 44) {
        self.init(title: book.title, author: book.author, coverID: book.coverID, width: width)
    }
    init(candidate c: Candidate, width: CGFloat = 44) {
        self.init(title: c.title, author: c.author, coverID: c.coverID, width: width)
    }
}

struct ScoreCircle: View {
    let score: Double
    let bucket: Bucket
    var size: CGFloat = 44

    var body: some View {
        Text(score, format: .number.precision(.fractionLength(1)))
            .font(.system(size: size * 0.36, weight: .heavy, design: .rounded))
            .foregroundStyle(bucket.color)
            .frame(width: size, height: size)
            .overlay(Circle().stroke(bucket.color, lineWidth: max(2.5, size * 0.05)))
            .accessibilityLabel(Text("Score \(score, specifier: "%.1f")"))
    }
}

struct BookRow: View {
    let book: Book
    var rank: Int? = nil
    var score: Double? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let rank {
                Text("\(rank)").font(.subheadline.weight(.heavy)).foregroundStyle(.secondary)
                    .frame(minWidth: 22)
            }
            CoverView(book: book)
            VStack(alignment: .leading, spacing: 2) {
                Text(book.title).font(.headline).lineLimit(2)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                if !book.note.isEmpty {
                    Text(book.note).font(.subheadline).italic().foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let score, let bucket = book.bucket {
                ScoreCircle(score: score, bucket: bucket)
            }
        }
        .padding(.vertical, 4)
    }

    private var subtitle: String {
        if book.status == .read, let f = book.finished {
            return book.author + " · " + f.formatted(date: .abbreviated, time: .omitted)
        }
        return book.author
    }
}
