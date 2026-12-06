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
    @State private var pets = 0
    @State private var busy = false
    /// Set once you've held the room to pet; until then the Pet button mentions that holding works too.
    @AppStorage("pet.usedHold") private var usedHold = false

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
                PetButton {
                    // One pet at a time: the purr and hearts play out in the room before the next.
                    guard !busy else { return }
                    busy = true
                    let counted = game.cuddle()
                    let line = counted ? String(localized: "Purrrr. A heart for today's pet.") : petLine(pets)
                    message = usedHold ? line : line + "\n" + String(localized: "You can also hold the room and stroke.")
                    pets += 1
                    if game.player?.purrHaptics ?? true { Haptics.purr(); CatSounds.purr() }
                    Task { try? await Task.sleep(for: .seconds(CatReaction.duration)); busy = false }
                }
                action(String(localized: "Play"), "wand.and.stars") {
                    // Too sleepy: say how far to the next play instead of opening a play that can't happen (Alvin).
                    if let steps = game.stepsToNextPlay {
                        message = String(localized: "\(game.catName) is too sleepy to play. Walk \(steps.formatted()) more steps for the next play.")
                    } else {
                        onPlay()
                    }
                }
                action(String(localized: "Treat"), "fish") {
                    switch game.giveTreat() {
                    case .treat(let treat):
                        message = String(localized: "Crunch crunch. \(game.catName) loved the \(treat.localizedName.lowercased()).")
                        Haptics.tap(); if game.player?.purrHaptics ?? true { CatSounds.crunch() }
                    case .fish:
                        message = String(localized: "Crunch crunch. \(game.catName) loved that fish.")
                        Haptics.tap(); if game.player?.purrHaptics ?? true { CatSounds.crunch() }
                    case nil:
                        message = String(localized: "No fish yet. Walk a little and \(game.catName) will find one.")
                    }
                }
                action(String(localized: "Dress up"), "tshirt") { onDressUp() }
                action(String(localized: "Photo"), "camera") { onPhoto() }
            }
    }

    private func petLine(_ n: Int) -> String {
        switch n % 3 {
        case 0: return String(localized: "Purrrr. \(game.catName) leans into the head rub.")
        case 1: return String(localized: "Purrrr. A slow blink from \(game.catName).")
        default: return String(localized: "Purrrr. \(game.catName) rolls over for a belly rub.")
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
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Bond with \(game.catName)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Spacer()
                Text("Level \(bond.level), \(bond.levelName.lowercased())").font(.footnote).foregroundStyle(Theme.ink2)
            }
            BondBar(bond: bond)
        }
        .card()
    }
}

/// The bond as a heart meter towards the next level (Alvin: a meter, not a count). Today's three hearts sit at the
/// end of the fill as their own slots, each marked with what earns it (a hand for a pet, a feather for a play, a fish
/// for a treat): filled once earned today, outlined until then, so you can see each one push the meter along.
struct BondBar: View {
    @Environment(GameStore.self) private var game
    let bond: Bond
    var height: CGFloat = 18

    private static let red = Color(hex: 0xE24B4A)
    private static let pale = Color(hex: 0xF6DADA)

    var body: some View {
        let today: [(CareDay.Heart, String, String)] = [
            (.pet, "hand.raised.fill", String(localized: "Pet")),
            (.play, "wand.and.stars", String(localized: "Play")),
            (.treat, "fish.fill", String(localized: "Treat")),
        ]
        let earnedToday = today.filter { game.hasHeart($0.0) }.count
        HStack(spacing: 8) {
            Image(systemName: "heart.fill").foregroundStyle(Self.red).accessibilityHidden(true)
            GeometryReader { geo in
                let span = Double(bond.pointsToNextLevel.map { $0 + (bond.points - lowerBound) } ?? 1)
                let unit = geo.size.width / CGFloat(max(1, span))
                // Hearts from before today, then today's three slots, each at least wide enough to see.
                let before = CGFloat(max(0, bond.points - lowerBound - earnedToday)) * unit
                let slot = max(unit, height + 4)
                let start = min(before, max(0, geo.size.width - slot * 3))
                ZStack(alignment: .leading) {
                    Capsule().fill(Self.pale)
                    Capsule().fill(Self.red).frame(width: max(0, start))
                    HStack(spacing: 2) {
                        ForEach(today, id: \.0) { item in
                            let has = game.hasHeart(item.0)
                            let symbol = item.1
                            RoundedRectangle(cornerRadius: height / 2)
                                .fill(has ? Self.red : Color.white)
                                .overlay(RoundedRectangle(cornerRadius: height / 2)
                                    .strokeBorder(Self.red.opacity(has ? 0 : 0.6), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])))
                                .overlay(Image(systemName: symbol).font(.system(size: height * 0.5, weight: .bold))
                                    .foregroundStyle(has ? Color.white : Self.red.opacity(0.7)))
                                .frame(width: slot - 2)
                        }
                    }
                    .offset(x: start)
                }
            }
            .frame(height: height)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(label(today)))
        .accessibilityValue(Text("\(Int(bond.progress * 100)) percent of the way to the next level"))
    }

    private var lowerBound: Int { Bond.levelThresholds[bond.level - 1] }

    private func label(_ today: [(CareDay.Heart, String, String)]) -> String {
        let parts = today.map { game.hasHeart($0.0) ? String(localized: "\($0.2), done today") : String(localized: "\($0.2), not yet today") }
        return String(localized: "Bond level \(bond.level), \(bond.levelName.lowercased()). Today's hearts: \(ListFormatter.localizedString(byJoining: parts))")
    }
}

/// The Pet button. While your cat purrs, its border fills as a ring, so you can see the petting going on (Alvin).
struct PetButton: View {
    @Environment(GameStore.self) private var game
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: "hand.raised").font(.system(size: 20, weight: .medium))
                Text("Pet").font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.cardBorder, lineWidth: 1.5))
            .overlay {
                if let reaction = game.reaction, reaction.kind == .purr {
                    TimelineView(.animation) { context in
                        let progress = min(1, context.date.timeIntervalSince(reaction.at) / CatReaction.duration)
                        RoundedRectangle(cornerRadius: 16)
                            .inset(by: 1)
                            .trim(from: 0, to: progress)
                            .stroke(Color(hex: 0xE24B4A), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .opacity(progress >= 1 ? 0 : 1)
                    }
                    .allowsHitTesting(false)
                }
            }
        }
        .accessibilityValue(game.reaction?.kind == .purr ? Text("Purring") : Text(""))
    }
}

/// Playtime with a feather wand. Drag the feather on its stick; your cat stalks it, wiggles, then pounces.
struct PlayView: View {
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var feather = CGPoint(x: 260, y: 90)
    @State private var cat = CGPoint(x: 110, y: 200)
    @State private var facingLeft = false
    @State private var pounces = 0
    @State private var started = false
    @State private var outOfEnergy = false
    /// What the cat is doing: stalking the feather, crouched and wiggling, mid-pounce, or landed and resting.
    @State private var phase: Phase = .stalk
    @State private var phaseStart = Date()
    @State private var pounceFrom = CGPoint.zero
    @State private var pounceTo = CGPoint.zero
    @State private var lastStep: Date?
    /// The cat only pounces again once you've moved the feather, so a still feather doesn't buzz on and on.
    @State private var teased = true
    @State private var cheer: String?
    @State private var area = CGSize(width: 340, height: 300)
    /// One play is a short session. When it's over the cat is happily tired and stops pouncing (Alvin: playing went
    /// on after "0 plays left").
    @State private var sessionStart: Date?
    @State private var tired = false
    static let session: TimeInterval = 40

    enum Phase { case stalk, crouch, pounce, rest }

    /// Points per second the cat trots, how close starts a crouch, and how long each part lasts.
    static let speed: CGFloat = 130
    static let crouchDistance: CGFloat = 90
    static let crouchTime: TimeInterval = 0.5
    static let pounceTime: TimeInterval = 0.32
    static let restTime: TimeInterval = 0.9

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Wave the feather and \(game.catName) will stalk it, wiggle and pounce.")
                .font(.footnote).foregroundStyle(Theme.ink2)
            Text("Playtime").font(.pixel(26)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            if outOfEnergy {
                // No play left: the cat naps instead, and nothing counts down (Alvin: it said tired but kept playing).
                VStack(spacing: 14) {
                    PixelSprite(grid: SpriteGrids.sleep, coat: game.player?.coat ?? .calico, scale: 7,
                                outfits: game.player?.outfitsWorn ?? [], outfitPose: .lie)
                    Text("\(game.catName) is too sleepy to play.").font(.headline).foregroundStyle(Theme.ink)
                    Text("Walk \((game.stepsToNextPlay ?? PlayEnergy.stepsPerPlay).formatted()) more steps for the next play.")
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
                .frame(maxWidth: .infinity, minHeight: 320)
                .background(Theme.peach, in: RoundedRectangle(cornerRadius: 18))
            } else {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Theme.peach
                    Rectangle().fill(Color(hex: 0xF3D9BB)).frame(height: 70).frame(maxHeight: .infinity, alignment: .bottom)
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
                        let now = context.date
                        ZStack(alignment: .topLeading) {
                            wand(in: geo.size)
                            catSprite(now)
                            if let cheer {
                                Text(cheer).font(.pixel(15, relativeTo: .callout)).foregroundStyle(Theme.ink)
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 10))
                                    .position(x: geo.size.width / 2, y: 24)
                                    .transition(.opacity)
                            }
                        }
                        .onChange(of: now) { _, now in step(now) }
                    }
                }
                .contentShape(Rectangle())
                // Drag anywhere to wave the wand; the feather follows your finger.
                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                    let moved = hypot(value.location.x - feather.x, value.location.y - feather.y) > 2
                    feather = CGPoint(x: min(max(16, value.location.x), geo.size.width - 16),
                                      y: min(max(16, value.location.y), geo.size.height - 30))
                    if moved { teased = true }
                    if reduceMotion { jumpToFeather() }
                })
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .onAppear { area = geo.size }
                .accessibilityElement()
                .accessibilityLabel(Text("Play area"))
                .accessibilityHint(Text("Drag to wave the feather"))
                .accessibilityAction(named: Text("Wave the feather")) { teased = true; jumpToFeather() }
            }
            .frame(height: 320)
            HStack(spacing: 12) {
                stat(String(localized: "Pounces"), "\(pounces)")
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    stat(String(localized: "This play"), tired ? String(localized: "All done") : timeLeft(at: context.date))
                }
            }
            Text(afterThisLine)
                .font(.footnote).foregroundStyle(Theme.ink2)
            }
            Spacer()
            Button("Done playing") { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(16)
        .background(Theme.cream)
        .onAppear {
            if !started {
                started = true
                outOfEnergy = !game.play()
                if !outOfEnergy { sessionStart = Date() }
            }
        }
    }

    /// A wooden stick from the bottom corner to the feather, with a string and the feather swinging on it.
    private func wand(in size: CGSize) -> some View {
        let handle = CGPoint(x: size.width - 12, y: size.height + 10)
        let tip = CGPoint(x: feather.x + (handle.x - feather.x) * 0.35, y: feather.y + (handle.y - feather.y) * 0.35 - 20)
        return ZStack(alignment: .topLeading) {
            Path { p in p.move(to: handle); p.addLine(to: tip) }
                .stroke(Color(hex: 0x8A5A3A), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            Path { p in
                p.move(to: tip)
                p.addQuadCurve(to: feather, control: CGPoint(x: (tip.x + feather.x) / 2, y: max(tip.y, feather.y) + 14))
            }
            .stroke(Theme.ink.opacity(0.6), lineWidth: 1.5)
            FeatherShape()
                .fill(Color(hex: 0xD4537E))
                .overlay(FeatherShape().stroke(Color(hex: 0x993556), lineWidth: 1))
                .frame(width: 18, height: 40)
                .rotationEffect(.degrees(Double((feather.x - tip.x) / 6)))
                .position(x: feather.x, y: feather.y + 14)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func catSprite(_ now: Date) -> some View {
        let since = now.timeIntervalSince(phaseStart)
        var at = cat
        var grid = SpriteGrids.walk
        var squash: CGFloat = 1
        switch phase {
        case .stalk:
            grid = Int(since / 0.18) % 2 == 0 ? SpriteGrids.walk : IdleAnimation.walkB
        case .crouch:
            // Low to the ground with a bum wiggle before the pounce.
            grid = SpriteGrids.walk
            squash = 0.82
            at.x += CGFloat(sin(since * 40)) * 2
        case .pounce:
            let p = min(1, since / Self.pounceTime)
            at = CGPoint(x: pounceFrom.x + (pounceTo.x - pounceFrom.x) * p,
                         y: pounceFrom.y + (pounceTo.y - pounceFrom.y) * p - CGFloat(sin(p * .pi)) * 40)
            grid = IdleAnimation.walkB
        case .rest:
            grid = IdleAnimation.happy(SpriteGrids.sit)
        }
        return PixelSprite(grid: grid, coat: game.player?.coat ?? .calico, scale: 4, flipped: facingLeft)
            .scaleEffect(x: 1, y: squash, anchor: .bottom)
            .position(at)
            .accessibilityHidden(true)
    }

    private func timeLeft(at date: Date) -> String {
        let left = max(0, Int((Self.session - date.timeIntervalSince(sessionStart ?? date)).rounded(.up)))
        return String(localized: "\(left) seconds")
    }

    /// What's left after this play: plays come back with steps.
    private var afterThisLine: String {
        let plays = game.player?.playEnergy.plays ?? 0
        if plays == 0 {
            return String(localized: "After this one, the next play comes with your next 1,000 steps.")
        }
        return String(AttributedString(localized: "After this one, ^[\(plays) more play](inflect: true) today. Every 1,000 steps brings another.").characters)
    }

    private func setPhase(_ next: Phase, _ now: Date) {
        phase = next
        phaseStart = now
    }

    private func step(_ now: Date) {
        defer { lastStep = now }
        guard let last = lastStep else { return }
        if !tired, let start = sessionStart, now.timeIntervalSince(start) >= Self.session {
            tired = true
            setPhase(.rest, now)
            withAnimation { cheer = String(localized: "\(game.catName) is happily tired.") }
            return
        }
        if tired { return }
        let dt = min(now.timeIntervalSince(last), 0.1)
        let since = now.timeIntervalSince(phaseStart)
        let dx = feather.x - cat.x, dy = (feather.y + 20) - cat.y
        let distance = max(0.001, (dx * dx + dy * dy).squareRoot())
        switch phase {
        case .stalk:
            if abs(dx) > 4 { facingLeft = dx < 0 }
            if distance < Self.crouchDistance && teased {
                setPhase(.crouch, now)
                Haptics.tap()
                return
            }
            // Trot after the feather, then wait a little way off if it stays still.
            let stopAt: CGFloat = teased ? 20 : 60
            let move = min(max(0, distance - stopAt), Self.speed * CGFloat(dt))
            cat = CGPoint(x: cat.x + dx / distance * move, y: min(cat.y + dy / distance * move, area.height - 30))
        case .crouch:
            if since >= Self.crouchTime {
                pounceFrom = cat
                pounceTo = CGPoint(x: feather.x - (facingLeft ? -18 : 18), y: min(feather.y + 24, area.height - 30))
                setPhase(.pounce, now)
            }
        case .pounce:
            if since >= Self.pounceTime {
                cat = pounceTo
                landed(now)
            }
        case .rest:
            if since >= Self.restTime { setPhase(.stalk, now) }
        }
    }

    private func landed(_ now: Date) {
        teased = false
        pounces += 1
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        setPhase(.rest, now)
        let lines = [String(localized: "Got it!"), String(localized: "Pounce!"), String(localized: "So quick!"),
                     String(localized: "Again, again!"), String(localized: "Gotcha!")]
        withAnimation { cheer = lines[pounces % lines.count] }
        Task {
            try? await Task.sleep(for: .seconds(1))
            withAnimation { cheer = nil }
        }
    }

    /// With Reduce Motion, the cat appears beside the feather and pounces, without running across.
    private func jumpToFeather() {
        guard teased, !tired, phase != .rest else { return }
        cat = CGPoint(x: feather.x - 30, y: min(feather.y + 24, area.height - 30))
        landed(Date())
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

/// A long, soft feather.
struct FeatherShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX + r.width * 0.3, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX - r.width * 0.3, y: r.midY))
        return p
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
                    FoldColumns {
                        preview(height: nil).padding(16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } trailing: {
                        ScrollView { choices.padding(16) }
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
                ForEach(Outfit.allCases.filter { $0.slot == slot && (!$0.isKeepsake || game.earnedOutfits.contains($0)) }) { outfit in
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
        case .bandana: return String(localized: "Biscuit's bandana")
        case .sunHat: return String(localized: "Sun hat")
        case .flowerCrown: return String(localized: "Flower crown")
        case .tiara: return String(localized: "Tiara")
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
        case .bandana, .sunHat, .flowerCrown, .tiara: return String(localized: "A keepsake from a cat you meet")
        }
    }

    var earnedLine: String {
        if isKeepsake, let cat = CatCatalogue.all.first(where: { $0.keepsake?.id == rawValue }) {
            return String(localized: "From \(cat.name)")
        }
        return String(localized: "Earned")
    }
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

// MARK: - Petting by hand

/// Hold the room to pet your cat; keep holding and stroke to keep going (Alvin: more interactive, and the same in
/// Cosy mode and at home). A hand strokes the cat's head, the cat purrs (a buzz and, with the ringer on, a sound),
/// hearts float up, and a bond meter shows today's hearts. The first cuddle each day earns the cuddle heart.
struct Pettable: ViewModifier {
    @Environment(GameStore.self) private var game
    var enabled = true
    @State private var active = false
    @State private var touch: CGPoint?
    @State private var size: CGSize = .zero
    @State private var loop: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            // At the top, between the room's corner buttons, where your finger on the cat doesn't hide it (Alvin).
            .overlay(alignment: .top) {
                if active {
                    HeadRubNote()
                        .padding(.top, 10).padding(.horizontal, 64)
                        .transition(.opacity).allowsHitTesting(false)
                }
            }
            .gesture(
                LongPressGesture(minimumDuration: 0.3, maximumDistance: 12)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onChanged { value in
                        guard enabled else { return }
                        if case .second(true, let drag) = value {
                            if !active { begin() }
                            if let drag { touch = drag.location }
                        }
                    }
                    .onEnded { _ in end() },
                including: enabled ? .all : .subviews
            )
            .accessibilityAction(named: Text("Pet \(game.catName)")) { petOnce() }
    }

    private func begin() {
        UserDefaults.standard.set(true, forKey: "pet.usedHold")
        withAnimation(.easeOut(duration: 0.15)) { active = true }
        let sound = game.player?.purrHaptics ?? true
        if sound { CatSounds.purr(loop: true) }
        loop = Task { @MainActor in
            while !Task.isCancelled {
                petOnce(sound: false)
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func end() {
        loop?.cancel()
        loop = nil
        CatSounds.stopPurr()
        withAnimation(.easeOut(duration: 0.3)) { active = false; touch = nil }
    }

    private func petOnce(sound: Bool = true) {
        game.cuddle()
        guard game.player?.purrHaptics ?? true else { return }
        Haptics.purr()
        if sound { CatSounds.purr() }
    }
}

/// What a head rub is doing, said small at the foot of the room while you hold (Alvin: the full bond meter there was
/// cramped and not about the head rub): your cat loves it, and whether it brought today's pet heart.
struct HeadRubNote: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let earnedNow = (game.reaction?.bondGain ?? 0) > 0
        HStack(spacing: 8) {
            Image(systemName: game.hasHeart(.pet) ? "heart.fill" : "heart")
                .foregroundStyle(Color(hex: 0xE24B4A))
            VStack(alignment: .leading, spacing: 1) {
                Text("\(game.catName) loves this").font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(earnedNow ? String(localized: "A heart for today's pet") : String(localized: "Today's pet heart is yours"))
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Hold to pet, with a purr, hearts and a small note about the head rub.
    func pettable(_ enabled: Bool = true) -> some View { modifier(Pettable(enabled: enabled)) }
}
