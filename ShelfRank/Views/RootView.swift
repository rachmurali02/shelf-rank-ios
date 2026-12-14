import SwiftUI

struct RootView: View {
    enum Tab: Hashable { case feed, lists, add, profile }

    @State private var tab: Tab = .lists
    @AppStorage("listStatus") private var listStatus: ReadStatus = .read

    var body: some View {
        TabView(selection: $tab) {
            FeedView(goAdd: { tab = .add })
                .tabItem { Label("Feed", systemImage: "house") }
                .tag(Tab.feed)
            ListsView(status: $listStatus, goAdd: { tab = .add })
                .tabItem { Label("My lists", systemImage: "list.number") }
                .tag(Tab.lists)
            AddView(onAdded: { status in
                listStatus = status
                tab = .lists
            })
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }
                .tag(Tab.add)
            ProfileView(goAdd: { tab = .add })
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(Tab.profile)
        }
    }
}
