import SwiftUI
import MeowtownCore

@main
struct MeowtownApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

enum Tab: Hashable { case home, town, collection, shop }

struct RootView: View {
    @State private var tab: Tab = .home

    var body: some View {
        TabView(selection: $tab) {
            HomePlaceholder()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(Tab.home)
            Text("Town")
                .tabItem { Label("Town", systemImage: "building.2") }
                .tag(Tab.town)
            Text("Collection")
                .tabItem { Label("Collection", systemImage: "square.grid.2x2") }
                .tag(Tab.collection)
            Text("Shop")
                .tabItem { Label("Shop", systemImage: "bag") }
                .tag(Tab.shop)
        }
        .tint(Theme.ink)
    }
}

struct HomePlaceholder: View {
    var body: some View {
        VStack(spacing: 16) {
            PixelSprite(grid: SpriteGrids.sit, coat: .calico, scale: 8)
                .accessibilityLabel("Mochi")
            Text("Living room").font(.pixel(26))
                .foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
    }
}
