import SwiftUI
import MeowtownCore

enum AppTab: Hashable { case home, town, collection }

/// The three launch tabs. The Shop tab joins in Phase 2.
struct RootView: View {
    @State private var tab: AppTab = {
        switch DemoOptions.screen {
        case "town", "friends", "visit": return .town
        case "collection": return .collection
        default: return .home
        }
    }()

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            NavigationStack { TownPlaceholder() }
                .tabItem { Label("Town", systemImage: "building.2") }
                .tag(AppTab.town)
            NavigationStack { CollectionView() }
                .tabItem { Label("Collection", systemImage: "square.grid.2x2") }
                .tag(AppTab.collection)
        }
        .tint(Theme.ink)
    }
}

/// The header on every main screen: a small line above a pixel title, with the bell and your picture on the right.
struct ScreenHeader<Leading: View>: View {
    @Environment(GameStore.self) private var game
    var subtitle: String
    var title: String
    var leading: Leading
    var onBell: () -> Void
    var onMe: () -> Void

    init(subtitle: String, title: String, onBell: @escaping () -> Void = {}, onMe: @escaping () -> Void = {},
         @ViewBuilder leading: () -> Leading) {
        self.subtitle = subtitle
        self.title = title
        self.leading = leading()
        self.onBell = onBell
        self.onMe = onMe
    }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) { leading; Text(subtitle) }
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(title)
                    .font(.pixel(26))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            Button(action: onBell) {
                Image(systemName: "bell")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .frame(width: Theme.touch, height: Theme.touch)
                    .background(Theme.card, in: Circle())
            }
            .accessibilityLabel(Text("Activity"))
            Button(action: onMe) {
                Group {
                    if let initial = game.player?.ownerName.first {
                        Text(String(initial).uppercased()).font(.headline).foregroundStyle(Theme.cream)
                    } else {
                        PixelSprite(grid: SpriteGrids.head, coat: game.player?.coat ?? .calico, scale: 3)
                    }
                }
                .frame(width: Theme.touch, height: Theme.touch)
                .background(game.player?.ownerName.isEmpty == false ? Theme.ink : Theme.card, in: Circle())
            }
            .accessibilityLabel(Text("Me"))
        }
    }
}

struct PlaceholderScreen: View {
    let title: String
    var body: some View {
        VStack {
            ScreenHeader(subtitle: "", title: title) { EmptyView() }
            Spacer()
            Text("Coming in this build", comment: "Placeholder while a screen is being built")
                .foregroundStyle(Theme.ink2)
            Spacer()
        }
        .padding(16)
        .background(Theme.cream)
    }
}

/// The town map arrives in Stage 4. Until then, the Town tab is where friends live.
struct TownPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(subtitle: String(localized: "Your town"), title: String(localized: "Town")) { EmptyView() }
            Text("The town map is on its way. Your friends are here for now.")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            NavigationLink { FriendsListView() } label: {
                Label("Friends", systemImage: "person.2").frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
        .padding(16)
        .background(Theme.cream)
        .navigationDestination(isPresented: .constant(DemoOptions.screen == "friends")) { FriendsListView() }
        .navigationDestination(isPresented: .constant(DemoOptions.screen == "visit")) { VisitView(friendID: DemoOptions.value(after: "-visitFriend") ?? "jamie") }
    }
}
