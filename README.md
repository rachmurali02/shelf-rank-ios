# Shelf rank for iPhone

Rank the books you read. Search for a book, say how it was, then pick between pairs until it finds its place; every ranked book gets a score out of 10.

- **Feed:** what you've ranked, started and saved.
- **My lists:** Read (ranked, with scores), Reading, Want to read.
- **Add:** search-as-you-type over millions of books from [Open Library](https://openlibrary.org), with real covers. Typos and half-typed words are fine.
- **Profile:** top books, score spread, how you felt, and an export of all your books.

Books are stored on the phone with SwiftData. No account and no server.

Requires **Xcode 16 or later** and **iOS 17 or later**.

## Run it on your iPhone (free, no developer account)

1. Clone this repo on your Mac and open `ShelfRank.xcodeproj`.
2. In Xcode, click the **ShelfRank** project → **ShelfRank** target → **Signing & Capabilities**:
   - **Team:** pick your Apple ID (Xcode → Settings → Accounts → **+** if it isn't listed). A free "Personal Team" is fine.
   - **Bundle Identifier:** change `com.example.shelfrank` to something unique to you, e.g. `com.yourname.shelfrank`.
3. Plug in your iPhone, choose it as the run destination at the top of Xcode, and press **Run** (⌘R).
4. On the phone, the first time: Settings → Privacy & Security → **Developer Mode** → On (it restarts). Then Settings → General → **VPN & Device Management** → trust your developer certificate.

With a free account, the app expires after 7 days. Just run it from Xcode again. Your books stay on the phone.

To try it without a phone, pick an iPhone simulator as the destination and press Run.

## Put it on the App Store

1. **Enroll** in the Apple Developer Program (US$99/year): https://developer.apple.com/programs/enroll/. Approval can take a day or two.
2. In Xcode, switch **Team** to your paid team.
3. In **App Store Connect** (https://appstoreconnect.apple.com), go to **Apps** → **+** → **New App**: platform iOS, your bundle ID, and a name. "Shelf rank" may be taken; pick a unique name if so.
4. Fill in the listing. Ready-to-use text is in [`APP_STORE.md`](APP_STORE.md).
5. **Privacy policy URL:** host [`PRIVACY.md`](PRIVACY.md) somewhere public (GitHub Pages, a Notion page, your site) and paste the link.
6. **App Privacy** questionnaire: answer **Data Not Collected**. Books never leave the phone, and search text is sent to Open Library only to fetch results.
7. **Screenshots:** run the app in the iPhone 16 Pro Max simulator (6.9" display), add a few books, and press ⌘S in the simulator to save screenshots.
8. **Upload:** in Xcode choose **Any iOS Device (arm64)**, then **Product → Archive**. In the Organizer, select **Distribute App → App Store Connect → Upload**.
9. Back in App Store Connect, pick the build on your version page and click **Submit for Review**. Reviews usually take 1–3 days.

To ship an update, bump **Version** (or **Build**) in the target's General tab and repeat steps 8–9.

## Project layout

```
ShelfRank/
  ShelfRankApp.swift        app entry, SwiftData container
  Models/Book.swift         Book model, read status, feelings (score bands)
  Models/Ranking.swift      scores, positions, insert ordering, local search
  Services/OpenLibrary.swift  search (plain → finish word → typo-tolerant) and covers
  Services/Exporter.swift   JSON export
  Views/                    tabs, ranking flow, detail, add/search
  Assets.xcassets           app icon, accent colour
  PrivacyInfo.xcprivacy     Apple privacy manifest
```

## How scores work

Feelings set the band: **I liked it** 6.7–10, **It was fine** 3.4–6.7, **I didn't like it** 0–3.4. Inside a band, each new book is placed by a binary search: you compare it with the middle book, then the middle of the half it belongs in, and so on. That takes about log₂(n) picks. A book's score comes from its position in the band; the top book gets the band's ceiling.

Book data and covers: [Open Library](https://openlibrary.org), Internet Archive.
