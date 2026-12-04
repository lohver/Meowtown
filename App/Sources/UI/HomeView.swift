import SwiftUI
import MeowtownCore

/// Home: the room Mochi is in, today's steps and the walk card. Expanded in Stage 2.
struct HomeView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(subtitle: stepsLine, title: String(localized: "Living room")) {
                    Image(systemName: "pawprint.fill").imageScale(.small).accessibilityHidden(true)
                }
                RoomSceneView(coat: game.player?.coat ?? .calico)
                if let error = game.loadError {
                    ErrorCard(message: error) { Task { await game.refresh() } }
                }
                WalkCard()
            }
            .padding(16)
        }
        .background(Theme.cream)
        .refreshable { await game.refresh() }
        .sheet(item: Binding(get: { game.pendingFinds.first }, set: { _ in
            if !game.pendingFinds.isEmpty { game.pendingFinds.removeFirst() }
        })) { find in
            FindCelebration(find: find, catName: game.player?.catName ?? "Mochi")
                .presentationDetents([.medium])
        }
    }

    private var stepsLine: String {
        String(localized: "\(game.today.total.formatted()) of \(game.goal.target.formatted()) steps")
    }
}

/// A simple room scene: wall, floor, Mochi. The full pixel room arrives in Stage 2.
struct RoomSceneView: View {
    var coat: Coat

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                Rectangle().fill(Color(hex: 0xF6E3C6))
                Rectangle().fill(Color(hex: 0xC99A6B)).frame(height: 80)
            }
            PixelSprite(grid: SpriteGrids.sit, coat: coat, scale: 5)
                .padding(.bottom, 24)
        }
        .frame(height: 262)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(Text("Mochi is sitting in the living room"))
    }
}

struct WalkCard: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today's walk").font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(game.today.total.formatted()) of \(game.goal.target.formatted())")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ProgressView(value: game.goalProgress)
                .tint(Theme.walk)
                .accessibilityLabel(Text("Progress to today's goal"))
            Text(nextLine).font(.footnote).foregroundStyle(Theme.ink2)
        }
        .card()
    }

    private var nextLine: String {
        guard let next = game.nextFind else {
            return String(localized: "Goal reached. Mochi came home with a surprise.")
        }
        let left = max(0, next.steps - game.stepsForFinds).formatted()
        if let reward = next.reward {
            return String(localized: "\(left) steps until Mochi finds a \(reward.displayName.lowercased()).")
        }
        return String(localized: "\(left) steps to the surprise.")
    }
}

struct ErrorCard: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(message).font(.subheadline).foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            Button("Try again", action: retry)
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: Theme.touch)
        }
        .card()
    }
}

struct FindCelebration: View {
    let find: NewFind
    let catName: String

    var body: some View {
        VStack(spacing: 16) {
            PixelSprite(grid: SpriteGrids.walk, coat: .calico, scale: 6)
            Text(title).font(.pixel(24)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            Text("At \(find.atSteps.formatted()) steps").foregroundStyle(Theme.ink2)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
    }

    private var title: String {
        if let kind = find.kind {
            return String(localized: "\(catName) found a \(kind.displayName.lowercased())!")
        }
        return String(localized: "\(catName) brought home a surprise!")
    }
}
