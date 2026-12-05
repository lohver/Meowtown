import SwiftUI
import UIKit
import MeowtownCore

/// The action bar that slides up when you tap Mochi: pet, play, treat, dress up, photo.
struct ActionBar: View {
    @Environment(GameStore.self) private var game
    @Binding var message: String
    var onPlay: () -> Void
    var onDressUp: () -> Void
    var onPhoto: () -> Void
    var onClose: () -> Void
    /// The open Duo splits the bar as on the board (DuoM): buttons on the left, what she says and the bond on the right.
    enum Part { case all, buttons, talk }
    var part: Part = .all

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if part != .buttons { SpeechBubble(text: message) }
            if part != .talk { buttons }
            if part != .buttons { BondCard() }
            if part != .talk {
                Button("Done", action: onClose)
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private var buttons: some View {
            HStack(spacing: 8) {
                action(String(localized: "Pet"), "hand.raised") {
                    game.cuddle()
                    message = String(localized: "Purrrr. \(game.catName) leans into the head rub.")
                    if game.player?.purrHaptics ?? true { Haptics.purr() }
                }
                action(String(localized: "Play"), "wand.and.stars") { onPlay() }
                action(String(localized: "Treat"), "fish") {
                    switch game.giveTreat() {
                    case .treat(let treat):
                        message = String(localized: "Crunch crunch. \(game.catName) loved the \(treat.localizedName.lowercased()).")
                        Haptics.tap()
                    case .fish:
                        message = String(localized: "Crunch crunch. \(game.catName) loved that fish.")
                        Haptics.tap()
                    case nil:
                        message = String(localized: "No spare fish yet. Walk a little and \(game.catName) will find one.")
                    }
                }
                action(String(localized: "Dress up"), "tshirt") { onDressUp() }
                action(String(localized: "Photo"), "camera") { onPhoto() }
            }
    }

    private func action(_ title: String, _ symbol: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 20, weight: .medium))
                Text(title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.cardBorder, lineWidth: 1.5))
        }
    }
}

struct BondCard: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let bond = game.player?.bond ?? Bond()
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Bond with \(game.catName)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Spacer()
                Text("Level \(bond.level), \(bond.levelName.lowercased())").font(.footnote).foregroundStyle(Theme.ink2)
            }
            ProgressView(value: bond.progress).tint(Color(hex: 0xE24B4A))
                .accessibilityLabel(Text("Bond progress"))
            Text("Grows with walks and cuddles. It never goes down.").font(.footnote).foregroundStyle(Theme.ink2)
        }
        .card()
    }
}

/// Playtime with a feather wand. Drag the feather; Mochi chases it.
struct PlayView: View {
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var feather = CGPoint(x: 260, y: 90)
    @State private var cat = CGPoint(x: 120, y: 150)
    @State private var pounces = 0
    @State private var started = false
    @State private var outOfEnergy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Drag the feather to tease \(game.catName)").font(.footnote).foregroundStyle(Theme.ink2)
            Text("Playtime").font(.pixel(26)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Theme.peach
                    Rectangle().fill(Color(hex: 0xF3D9BB)).frame(height: 70).frame(maxHeight: .infinity, alignment: .bottom)
                    PixelSprite(grid: SpriteGrids.walk, coat: game.player?.coat ?? .calico, scale: 4, flipped: feather.x < cat.x)
                        .position(cat)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(Color(hex: 0xD4537E))
                        .position(feather)
                        .gesture(DragGesture().onChanged { value in
                            feather = CGPoint(x: min(max(20, value.location.x), geo.size.width - 20),
                                              y: min(max(20, value.location.y), geo.size.height - 20))
                            chase()
                        })
                        .accessibilityLabel(Text("Feather"))
                        .accessibilityHint(Text("Drag to move the feather"))
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .frame(height: 300)
            HStack(spacing: 12) {
                stat(String(localized: "Pounces"), "\(pounces)")
                stat(String(localized: "Play energy"), String(AttributedString(localized: "^[\(game.player?.playEnergy.plays ?? 0) play](inflect: true) left").characters))
            }
            Text("Every 1,000 steps refills one play. \(game.catName) plays best after a walk.")
                .font(.footnote).foregroundStyle(Theme.ink2)
            Spacer()
            Button("Done playing") { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(16)
        .background(Theme.cream)
        .onAppear {
            if !started {
                started = true
                outOfEnergy = !game.play()
            }
        }
        .alert(Text("\(game.catName) is tired"), isPresented: $outOfEnergy) {
            Button("OK") { dismiss() }
        } message: {
            Text("Every 1,000 steps refills one play.")
        }
    }

    private func chase() {
        let dx = feather.x - cat.x, dy = feather.y - cat.y
        let distance = (dx * dx + dy * dy).squareRoot()
        if distance < 40 {
            pounces += 1
            Haptics.tap()
        }
        let move = { cat = CGPoint(x: cat.x + dx * 0.25, y: cat.y + dy * 0.25) }
        if reduceMotion { move() } else { withAnimation(.easeOut(duration: 0.25), move) }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.footnote).foregroundStyle(Theme.ink2)
            Text(value).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Dress up: head and neck outfits, all earned by walking.
struct DressUpView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @Dismiss private var dismiss
    @State private var slot: OutfitSlot = .head

    var body: some View {
        NavigationStack {
            Group {
                if fold.isOpen {
                    // As on the board (DuoC): your cat large on the left, the outfits on the right.
                    HStack(alignment: .top, spacing: fold.foldWidth) {
                        preview(height: nil).padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        ScrollView { choices.padding(16) }
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            preview(height: 260)
                            choices
                        }
                        .padding(16)
                    }
                }
            }
            .background(Theme.cream)
            .boardTitle(Text("Dress up"), kicker: Text(game.catName))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private func preview(height: CGFloat?) -> some View {
        ZStack(alignment: .bottom) {
            Theme.peach
            PixelSprite(grid: SpriteGrids.sit, coat: game.player?.coat ?? .calico, scale: fold.isOpen ? 14 : 10,
                        outfits: game.player?.outfitsWorn ?? [])
                .padding(.bottom, 20)
        }
        .frame(maxHeight: height ?? .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .accessibilityElement()
        .accessibilityLabel(Text(wearingDescription))
    }

    private var choices: some View {
        VStack(spacing: 16) {
            Picker(String(localized: "Slot"), selection: $slot) {
                Text("Head").tag(OutfitSlot.head)
                Text("Neck").tag(OutfitSlot.neck)
            }
            .pickerStyle(.segmented)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(Outfit.allCases.filter { $0.slot == slot }) { outfit in
                    OutfitTile(outfit: outfit,
                               earned: game.earnedOutfits.contains(outfit),
                               worn: game.player?.outfitsWorn.contains(outfit) == true,
                               coat: game.player?.coat ?? .calico) {
                        game.toggle(outfit)
                    }
                }
            }
            Text("Outfits are earned by walking.")
                .font(.footnote).foregroundStyle(Theme.ink2)
        }
    }

    private var wearingDescription: String {
        let worn = (game.player?.outfitsWorn ?? []).map(\.displayName.localizedLowercase)
        if worn.isEmpty { return String(localized: "\(game.catName), wearing nothing special") }
        return String(localized: "\(game.catName) wearing \(worn.formatted(.list(type: .and)))")
    }
}

struct OutfitTile: View {
    var outfit: Outfit
    var earned: Bool
    var worn: Bool
    var coat: Coat
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                PixelSprite(grid: SpriteGrids.sit, coat: coat, scale: 3, outfits: [outfit])
                    .opacity(earned ? 1 : 0.4)
                Text(outfit.displayName).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(worn ? String(localized: "Worn") : (earned ? outfit.earnedLine : outfit.howToEarn))
                    .font(.caption2).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .padding(6)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(worn ? Theme.ink : Theme.cardBorder, lineWidth: worn ? 2 : 1.5))
        }
        .disabled(!earned)
        .accessibilityLabel(Text(outfit.displayName))
        .accessibilityValue(Text(worn ? String(localized: "Worn") : (earned ? String(localized: "Earned") : outfit.howToEarn)))
    }
}

extension Outfit {
    var displayName: String {
        switch self {
        case .bellCollar: return String(localized: "Bell collar")
        case .partyHat: return String(localized: "Party hat")
        case .crown: return String(localized: "Crown")
        case .beanie: return String(localized: "Beanie")
        case .scarf: return String(localized: "Scarf")
        case .rainHat: return String(localized: "Rain hat")
        }
    }

    var howToEarn: String {
        switch self {
        case .bellCollar: return String(localized: "Comes with your kitten")
        case .partyHat: return String(localized: "Your first 10,000-step day")
        case .crown: return String(localized: "A 7-day streak")
        case .beanie: return String(localized: "Walk in December")
        case .scarf: return String(localized: "50,000 steps in total")
        case .rainHat: return String(localized: "100,000 steps in all")
        }
    }

    var earnedLine: String { String(localized: "Earned") }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func purr() {
        let generator = UIImpactFeedbackGenerator(style: .soft)
        for i in 0..<4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(i * 120)) { generator.impactOccurred(intensity: 0.5) }
        }
    }
}
