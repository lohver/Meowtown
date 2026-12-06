import SwiftUI
import MeowtownCore

enum AppTab: Hashable { case home, town, collection }

/// The three launch tabs. The Shop tab joins in Phase 2.
struct RootView: View {
    @State private var tab: AppTab = {
        switch DemoOptions.screen {
        case "town", "friends", "visit", "projects", "townPostcard", "friendTown": return .town
        case "collection": return .collection
        default: return .home
        }
    }()

    @Environment(\.fold) private var fold

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView() }.duoTabSpace()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            NavigationStack { TownView() }.duoTabSpace()
                .tabItem { Label("Town", systemImage: "building.2") }
                .tag(AppTab.town)
            NavigationStack { CollectionView() }.duoTabSpace()
                .tabItem { Label("Collection", systemImage: "square.grid.2x2") }
                .tag(AppTab.collection)
        }
        .tint(Theme.ink)
        // On the open Duo the tabs sit in the right half, as on the board, never across the fold.
        .overlay(alignment: .bottomTrailing) {
            if fold.isOpen {
                // Centred in the right half.
                DuoTabBar(tab: $tab)
                    .frame(width: fold.trailingWidth)
                    .padding(.bottom, 12)
            }
        }
    }
}

/// The tab bar on the open Duo. It looks like the phone's iOS tab bar (a floating capsule, filled icons over their
/// names, a soft pill behind the selected tab) but sits in the right half, never across the fold.
struct DuoTabBar: View {
    @Binding var tab: AppTab

    var body: some View {
        HStack(spacing: 0) {
            item(.home, "Home", "house.fill")
            item(.town, "Town", "building.2.fill")
            item(.collection, "Collection", "square.grid.2x2.fill")
        }
        .padding(4)
        .frame(width: 274, height: 62)
        .background(Color(hex: 0xFFFDEE).opacity(0.96), in: Capsule())
        .shadow(color: Theme.ink.opacity(0.14), radius: 14, y: 8)
    }

    private func item(_ value: AppTab, _ title: LocalizedStringKey, _ icon: String) -> some View {
        Button { tab = value } label: {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 20))
                Text(title).font(.caption2.weight(tab == value ? .semibold : .medium))
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(tab == value ? Color(hex: 0xECE8D9) : Color.clear, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(tab == value ? .isSelected : [])
    }
}

private extension View {
    /// Hides the system tab bar on the open Duo (DuoTabBar takes its place) and leaves room for it at the bottom.
    func duoTabSpace() -> some View { modifier(DuoTabSpace()) }
}

private struct DuoTabSpace: ViewModifier {
    @Environment(\.fold) private var fold
    func body(content: Content) -> some View {
        content
            .toolbar(fold.isOpen ? .hidden : .automatic, for: .tabBar)
            .safeAreaPadding(.bottom, fold.isOpen ? 80 : 0)
    }
}

/// The header on every main screen: a small line above a pixel title, with the bell and your picture on the right.
struct ScreenHeader<Leading: View>: View {
    var subtitle: String
    var title: String
    var leading: Leading
    var onBell: (() -> Void)?
    var onMe: (() -> Void)?
    /// Extra round buttons before the bell, such as Decorate and Cosy mode on the open Duo home.
    var extras: AnyView?
    /// Off where the bell and picture sit elsewhere, such as at the top right of the open Duo.
    var showsButtons = true

    init(subtitle: String, title: String, onBell: (() -> Void)? = nil, onMe: (() -> Void)? = nil,
         extras: AnyView? = nil, showsButtons: Bool = true, @ViewBuilder leading: () -> Leading) {
        self.showsButtons = showsButtons
        self.subtitle = subtitle
        self.title = title
        self.leading = leading()
        self.onBell = onBell
        self.onMe = onMe
        self.extras = extras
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
            if showsButtons { HeaderButtons(extras: extras, onBell: onBell, onMe: onMe) }
        }
    }
}

/// The bell and your picture, the same on every screen and on both halves of the Duo.
/// Screens that don't handle them open Activity and Me themselves.
struct HeaderButtons: View {
    @Environment(GameStore.self) private var game
    var extras: AnyView? = nil
    var onBell: (() -> Void)? = nil
    var onMe: (() -> Void)? = nil
    @State private var showingActivity = false
    @State private var showingMe = false

    var body: some View {
        HStack(spacing: 8) {
            if let extras { extras }
            Button { if let onBell { onBell() } else { showingActivity = true } } label: {
                Image(systemName: "bell")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .frame(width: Theme.touch, height: Theme.touch)
                    .background(Theme.card, in: Circle())
            }
            .accessibilityLabel(Text("Activity"))
            Button { if let onMe { onMe() } else { showingMe = true } } label: {
                ProfilePicture(size: Theme.touch)
            }
            .accessibilityLabel(Text("Me"))
        }
        .navigationDestination(isPresented: $showingActivity) { ActivityView() }
        .navigationDestination(isPresented: $showingMe) { MeView() }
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

/// Your picture: the photo you chose, otherwise your initial, otherwise your cat.
struct ProfilePicture: View {
    @Environment(GameStore.self) private var game
    var size: CGFloat

    var body: some View {
        Group {
            if let data = game.player?.ownerPhoto, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let initial = game.player?.ownerName.first {
                Text(String(initial).uppercased()).font(size > 50 ? .title2.weight(.semibold) : .headline)
                    .foregroundStyle(Theme.cream)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.ink)
            } else {
                PixelSprite(grid: SpriteGrids.head, coat: game.player?.coat ?? .calico, scale: size > 50 ? 6 : 3)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.card)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}
