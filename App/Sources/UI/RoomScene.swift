import SwiftUI
import CoreGraphics
import MeowtownCore

/// Renders scene rectangles into images once and keeps them.
@MainActor
enum SceneCache {
    private static var images: [[PixelRect]: CGImage] = [:]

    static func image(_ rects: [PixelRect], width: Int = SceneArt.width, height: Int = SceneArt.height) -> CGImage? {
        if let cached = images[rects] { return cached }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for r in rects {
            let r8 = UInt8((r.rgb >> 16) & 0xFF), g8 = UInt8((r.rgb >> 8) & 0xFF), b8 = UInt8(r.rgb & 0xFF)
            for y in max(0, r.y)..<min(height, r.y + r.h) {
                for x in max(0, r.x)..<min(width, r.x + r.w) {
                    let i = (y * width + x) * 4
                    bytes[i] = r8; bytes[i + 1] = g8; bytes[i + 2] = b8; bytes[i + 3] = 0xFF
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return nil }
        if images.count > 32 { images.removeAll() }
        images[rects] = image
        return image
    }

    /// The colour at the middle of the top row and of the bottom row: the wall and the floor,
    /// so a room can carry on past its picture to fill a taller screen.
    static func edgeColours(_ rects: [PixelRect]) -> (top: UInt32, bottom: UInt32) {
        func colour(atY y: Int) -> UInt32 {
            let x = SceneArt.width / 2
            return rects.last { x >= $0.x && x < $0.x + $0.w && y >= $0.y && y < $0.y + $0.h }?.rgb ?? 0xF3E3C8
        }
        return (colour(atY: 1), colour(atY: SceneArt.height - 2))
    }
}

/// A short reaction in the room after a pet or a treat. Lives here because the widget shares this file.
struct CatReaction: Equatable {
    enum Kind { case purr, munch }
    var kind: Kind
    var at: Date
    /// Hearts this one added, floated up as "+1 heart". Zero once today's heart for it is already earned.
    var bondGain = 0
    /// How long the reaction shows in the room.
    static let duration: TimeInterval = 2.4
    func isShowing(at date: Date) -> Bool { date.timeIntervalSince(at) < Self.duration }
}

/// Frames for the room: four a second while the cat sits or sleeps, eight while it trots across the floor,
/// fifteen while hearts float up. Keeps the scene cheap when little is moving.
struct IdleSchedule: TimelineSchedule {
    var fast: Bool
    var wanders: Bool
    var changes: [Int] = []

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> AnyIterator<Date> {
        var next = startDate
        let fast = fast, wanders = wanders, changes = changes
        return AnyIterator {
            let current = next
            let step: TimeInterval
            if fast {
                step = 1.0 / 15
            } else if wanders, let kind = Optional(IdleBehaviour.state(at: current.timeIntervalSinceReferenceDate,
                                                                          roomChangeHours: changes).kind),
                      [.walk, .zoomies, .play].contains(kind) {
                step = kind == .zoomies ? 1.0 / 12 : 1.0 / 8
            } else {
                step = 0.25
            }
            next = current.addingTimeInterval(mode == .lowFrequency ? max(step, 1) : step)
            return current
        }
    }
}

/// How Mochi is shown in a room.
enum CatPose { case sitting, walking, sleeping }

struct RoomScene: View {
    var room: RoomKind
    var evening: Bool
    var shelf: Set<FindKind>
    var coat: Coat
    var pose: CatPose
    var outfits: [Outfit] = []
    var furniture: [Furniture] = []
    var wall: WallStyle = .cream
    /// Notes pinned to the corkboard. The board only appears once the first note arrives.
    var corkboardNotes = 0
    var onCorkboard: (() -> Void)?
    /// Visiting cats, drawn sitting beside the main cat.
    var guests: [Coat] = []
    /// Seasonal decorations over the living room while an event is on.
    var decor: [PixelRect] = []
    var showsCat = true
    /// A purr or a happy munch just now, shown with closed happy eyes, a little bob and hearts.
    var reaction: CatReaction? = nil
    var accessibilityText: Text
    /// Rounded on the phone; square when two rooms join edge to edge on the open Duo.
    var cornerRadius: CGFloat = 18
    /// Widgets don't animate: they show the room at one moment, the cat where it is at that time.
    var frozenAt: TimeInterval? = nil
    /// Things the cat thinks now and then, shown in a little bubble above them.
    var thoughts: [String] = []
    /// The hours the cat moves to another room, so it walks out and in at the door instead of jumping.
    var roomChangeHours: [Int] = []
    /// Bedtime light (11pm to 6am): lamps off, the room in moonlight blue, as opposed to the warm evening light.
    var night = false
    /// The little living touches (twinkling stars, morning sun, rain, steam, a passing bird). Cosy mode turns them
    /// off while it rests, to save power.
    var ambient = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / CGFloat(SceneArt.width)
            ZStack(alignment: .topLeading) {
                if let image = SceneCache.image(rects) {
                    Image(decorative: image, scale: 1)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: geo.size.width, height: geo.size.width * 0.75)
                }
                ambience(s: s, width: geo.size.width)
                if room != .bedroom { bowls(at: s) }
                if room == .livingRoom, corkboardNotes > 0, let onCorkboard {
                    Button(action: onCorkboard) {
                        Rectangle().fill(Color.clear).contentShape(Rectangle())
                    }
                    .frame(width: 92 * s, height: 48 * s)
                    .offset(x: 204 * s, y: 84 * s)
                }
                if let frozenAt {
                    guestCats(at: s, t: nil)
                    if showsCat { cat(at: s, blink: false, tick: 0, time: frozenAt) }
                } else if reduceMotion || Self.stillForTests {
                    guestCats(at: s, t: nil)
                    if showsCat {
                        cat(at: s, blink: false, tick: 0)
                        // Still shows that the cat is happy, without movement: one heart while the reaction lasts.
                        TimelineView(.periodic(from: .now, by: 0.5)) { context in
                            if let reaction, reaction.isShowing(at: context.date) { hearts(at: s, elapsed: nil) }
                        }
                    }
                } else {
                    // A few small idle moments at four frames a second: blinking, visitors blinking in their own
                    // time, and sleepy z's. A pet or a treat runs smoother while the hearts float up.
                    TimelineView(IdleSchedule(fast: reaction != nil, wanders: pose == .sitting, changes: roomChangeHours)) { context in
                        let t = context.date.timeIntervalSinceReferenceDate
                        guestCats(at: s, t: t)
                        if showsCat {
                            if let reaction, reaction.isShowing(at: context.date) {
                                let elapsed = context.date.timeIntervalSince(reaction.at)
                                let spot = appearance(at: t, blink: false)
                                happyCat(at: s, bob: Int(elapsed / 0.3) % 2 == 0, spot: spot)
                                hearts(at: s, elapsed: elapsed, spot: spot.at, flipped: spot.flipped)
                            } else {
                                cat(at: s, blink: t.truncatingRemainder(dividingBy: 4.5) < 0.25, tick: Int(t / 0.75), time: t)
                                thought(at: s, time: t)
                            }
                        }
                    }
                }
            }
        }
        .overlay {
            if night {
                // Moonlight: everything goes a deep blue, with a little pale light falling from the window side.
                ZStack {
                    Color(hex: 0x23305E).blendMode(.multiply).opacity(0.7)
                    RadialGradient(colors: [Color(hex: 0xBFD3FF).opacity(0.22), .clear], center: .topLeading,
                                   startRadius: 0, endRadius: 260)
                        .blendMode(.screen)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
        // VoiceOver hears the purr or the munch too.
        .accessibilityValue(reaction.map { $0.kind == .purr ? Text("Purring") : Text("Munching a treat") } ?? Text(""))
        .accessibilityActions {
            if room == .livingRoom, corkboardNotes > 0, let onCorkboard {
                Button("Open the guest book", action: onCorkboard)
            }
        }
    }

    /// Friends' cats and event visitors. Each blinks on its own beat, so they don't blink in step.
    @ViewBuilder
    private func guestCats(at s: CGFloat, t: TimeInterval?) -> some View {
        ForEach(Array(guests.prefix(3).enumerated()), id: \.offset) { i, guestCoat in
            let spot = [CGPoint(x: 196, y: 150), CGPoint(x: 40, y: 156), CGPoint(x: 250, y: 120)][i]
            let blink = t.map { ($0 + Double(i) * 1.7).truncatingRemainder(dividingBy: 5.2) < 0.25 } ?? false
            PixelSprite(grid: blink ? IdleAnimation.blinking(SpriteGrids.sit) : SpriteGrids.sit, coat: guestCoat, scale: 4 * s)
                .offset(x: spot.x * s, y: spot.y * s)
                .accessibilityHidden(true)
        }
    }

    /// The cat at a moment in time. Asleep at night and in the bedroom; otherwise wandering about (IdleBehaviour):
    /// sitting, trotting to a new spot, looking round, loafing, napping or standing for a stretch.
    @ViewBuilder
    private func cat(at s: CGFloat, blink: Bool, tick: Int, time: TimeInterval? = nil) -> some View {
        let look = appearance(at: time, blink: blink)
        PixelSprite(grid: look.grid, coat: coat, scale: 4 * s, flipped: look.flipped,
                    outfits: outfits, outfitPose: look.outfitPose)
            // The z's hang off the sprite itself, measured up from its bottom edge, so they always start at the top of
            // the head whatever the sprite's frame (an outfit adds room above it) or where the room is drawn
            // (Alvin, twice: they weren't above the head).
            // Asleep, the cat breathes: a slow rise and fall.
            .scaleEffect(x: 1, y: look.sleeping && time != nil ? 1 + 0.025 * sin((time ?? 0) * 1.7) : 1, anchor: .bottom)
            .overlay(alignment: .bottomLeading) {
                if look.sleeping { sleepyZs(look: look, s: s, clock: time ?? Double(tick) * 0.75) }
            }
            .offset(x: look.at.x * s, y: look.at.y * s)
    }

    /// Three z's floating up one after another from the top of the head, growing and fading as they rise.
    /// The lying cat's head is its last 8 columns (its first 8 facing left), and its top is 10 rows up.
    private func sleepyZs(look: Look, s: CGFloat, clock: TimeInterval) -> some View {
        let width = CGFloat(look.grid.first?.count ?? 0)
        let rows = CGFloat(look.grid.count)
        let headX = (look.flipped ? 4.0 : width - 4) * 4
        return ZStack(alignment: .bottomLeading) {
            ForEach(0..<3, id: \.self) { i in
                let phase = (clock / 3 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let size = 1.6 + CGFloat(phase) * 1.4
                PixelZ(size: size * s, colour: night ? Color.white : Theme.ink2)
                    .opacity(phase < 0.15 ? phase / 0.15 : (1 - phase) / 0.85)
                    .offset(x: (headX - size * 2.5 + CGFloat(phase) * (look.flipped ? -10 : 10)) * s,
                            y: -(rows * 4 + 3 + CGFloat(phase) * 26) * s)
            }
        }
        .frame(width: 0, height: 0, alignment: .bottomLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct Look {
        var grid: [String]
        var at: CGPoint
        var flipped = false
        var sleeping = false
        var outfitPose: OutfitPose = .sit
    }

    /// How much lower a lying cat sits than a sitting one, so both rest on the same floor (16 rows against 10).
    private static let lieDrop: CGFloat = 24

    /// Which sprite, where and which way, on the 320 x 240 grid.
    private func appearance(at time: TimeInterval?, blink: Bool) -> Look {
        let base = catPosition
        guard pose == .sitting, let time else {
            let sprite = blink && pose == .sitting ? IdleAnimation.blinking(grid) : grid
            return Look(grid: sprite, at: base, sleeping: pose == .sleeping,
                        outfitPose: pose == .sleeping ? .lie : (pose == .walking ? .walk : .sit))
        }
        let state = IdleBehaviour.state(at: time, roomChangeHours: roomChangeHours)
        let range = floorRange
        let x = range.lowerBound + (range.upperBound - range.lowerBound) * state.x
        switch state.kind {
        case .walk, .zoomies:
            return Look(grid: state.frame == 0 ? SpriteGrids.walk : IdleAnimation.walkB,
                        at: CGPoint(x: x, y: base.y + 12), flipped: state.facingLeft, outfitPose: .walk)
        case .play:
            // Batting the yarn: up on all fours, then crouched low.
            if state.frame == 0 {
                return Look(grid: SpriteGrids.walk, at: CGPoint(x: x, y: base.y + 12), flipped: state.facingLeft, outfitPose: .walk)
            }
            return Look(grid: SpriteGrids.loaf, at: CGPoint(x: x, y: base.y + Self.lieDrop), flipped: state.facingLeft,
                        outfitPose: .lie)
        case .stretch:
            return Look(grid: SpriteGrids.walk, at: CGPoint(x: x, y: base.y + 12), flipped: state.facingLeft, outfitPose: .walk)
        case .loaf:
            return Look(grid: blink ? SpriteGrids.sleep : SpriteGrids.loaf, at: CGPoint(x: x, y: base.y + Self.lieDrop),
                        flipped: state.facingLeft, outfitPose: .lie)
        case .nap:
            return Look(grid: SpriteGrids.sleep, at: CGPoint(x: x, y: base.y + Self.lieDrop), flipped: state.facingLeft,
                        sleeping: true, outfitPose: .lie)
        case .eat, .drink:
            // Head down at the bowl, bobbing as they eat or lap.
            return Look(grid: IdleAnimation.blinking(SpriteGrids.sit),
                        at: CGPoint(x: x, y: base.y + (state.frame == 0 ? 2 : 4)), flipped: state.facingLeft)
        case .sit, .lookAround:
            return Look(grid: blink ? IdleAnimation.blinking(SpriteGrids.sit) : SpriteGrids.sit,
                        at: CGPoint(x: x, y: base.y), flipped: state.facingLeft)
        }
    }

    /// The room's living touches, moving a few times a second; still in widgets, with Reduce Motion and in tests.
    @ViewBuilder
    private func ambience(s: CGFloat, width: CGFloat) -> some View {
        let still = frozenAt != nil || reduceMotion || Self.stillForTests || !ambient
        Group {
            if still {
                RoomAmbience(room: room, furniture: furniture, date: frozenAt.map { Date(timeIntervalSinceReferenceDate: $0) } ?? Date(),
                             s: s, evening: evening, dark: evening || night)
            } else {
                TimelineView(.periodic(from: .now, by: 1.0 / 6)) { context in
                    RoomAmbience(room: room, furniture: furniture, date: context.date, s: s, evening: evening, dark: evening || night)
                }
            }
        }
        .frame(width: width, height: width * 0.75)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The food bowl at the left of the floor and the water bowl at the right, where the cat eats and drinks.
    @ViewBuilder
    private func bowls(at s: CGFloat) -> some View {
        let range = floorRange
        let floor = catPosition.y + 64
        bowl(food: true).frame(width: 16 * s, height: 7 * s)
            .offset(x: (range.lowerBound - 18) * s, y: (floor - 7) * s)
        bowl(food: false).frame(width: 16 * s, height: 7 * s)
            .offset(x: (range.upperBound + 70) * s, y: (floor - 7) * s)
        // While playing, the ball of yarn.
        if pose == .sitting, showsCat, frozenAt == nil, !reduceMotion, !Self.stillForTests {
            TimelineView(.periodic(from: .now, by: 1.0 / 8)) { context in
                let state = IdleBehaviour.state(at: context.date.timeIntervalSinceReferenceDate, roomChangeHours: roomChangeHours)
                if state.kind == .play, let toy = state.toyX {
                    let x = range.lowerBound + (range.upperBound - range.lowerBound) * toy + 30
                    Circle().fill(Color(hex: 0xE87AA0))
                        .overlay(Circle().strokeBorder(Color(hex: 0xB8487A), lineWidth: 1 * s))
                        .frame(width: 9 * s, height: 9 * s)
                        .offset(x: x * s, y: (floor - 9) * s)
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func bowl(food: Bool) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(food ? Color(hex: 0x8A5A3B) : Color(hex: 0x9FD3EA)).frame(height: 2)
            Rectangle().fill(food ? Color(hex: 0xD85A30) : Color(hex: 0x4A86C8))
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 3, bottomTrailingRadius: 3))
        .accessibilityHidden(true)
    }

    /// Where on the floor the cat wanders, as the left edge of the sprite.
    private var floorRange: ClosedRange<CGFloat> {
        switch room {
        case .bathroom: return 60...190
        case .attic: return 70...200
        default: return 40...200
        }
    }

    /// Eyes closed in a happy line, bobbing a pixel up and down as the cat purrs or munches.
    @ViewBuilder
    private func happyCat(at s: CGFloat, bob: Bool, spot: Look) -> some View {
        // A pet or a treat brings the cat to sit up, eyes closed happily, wherever they were.
        let sitting = pose == .sitting
        let sprite = sitting ? IdleAnimation.happy(SpriteGrids.sit) : grid
        let y = sitting ? catPosition.y : spot.at.y
        PixelSprite(grid: sprite, coat: coat, scale: 4 * s, flipped: spot.flipped, outfits: outfits,
                    outfitPose: sitting ? .sit : spot.outfitPose)
            .offset(x: spot.at.x * s, y: (y - (bob ? 1.5 : 0)) * s)
        if reaction?.kind == .purr {
            Text("prrr")
                .font(.pixel(10 * s * 2, relativeTo: .caption))
                .foregroundStyle(Theme.ink2.opacity(bob ? 0.9 : 0.6))
                .offset(x: (spot.at.x - 30) * s, y: (y + 8) * s)
                .accessibilityHidden(true)
        }
    }

    /// Every third moment, while the cat is sitting or lying awake, a thought for five seconds.
    @ViewBuilder
    private func thought(at s: CGFloat, time: TimeInterval) -> some View {
        let n = Int(time / IdleBehaviour.moment)
        let into = time - Double(n) * IdleBehaviour.moment
        let state = IdleBehaviour.state(at: time, roomChangeHours: roomChangeHours)
        if !thoughts.isEmpty, pose == .sitting, n % 3 == 1, into > 1, into < 6,
           [.sit, .lookAround, .loaf].contains(state.kind) {
            let look = appearance(at: time, blink: false)
            let text = thoughts[abs(n / 3) % thoughts.count]
            let width = CGFloat(look.grid.first?.count ?? 17)
            let headX = look.at.x + (look.flipped ? 4 : width - 6) * 4
            let roomWidth = CGFloat(SceneArt.width)
            // Kept inside the room: it grows right from the head on the left half, left from it on the right half.
            let onLeft = headX < roomWidth / 2
            VStack(alignment: onLeft ? .leading : .trailing, spacing: 1 * s) {
                Text(text)
                    .font(.pixel(8 * s * 2, relativeTo: .caption))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(onLeft ? .leading : .trailing)
                    .frame(maxWidth: 130 * s, alignment: onLeft ? .leading : .trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 5 * s).padding(.vertical, 3 * s)
                    .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 6 * s))
                HStack(spacing: 2 * s) {
                    Circle().fill(Color.white.opacity(0.95)).frame(width: 4 * s, height: 4 * s)
                    Circle().fill(Color.white.opacity(0.95)).frame(width: 2.5 * s, height: 2.5 * s)
                }
                .padding(.horizontal, 8 * s)
            }
            .padding(.leading, onLeft ? max(4, headX - 10) * s : 0)
            .padding(.trailing, onLeft ? 0 : max(4, roomWidth - headX - 10) * s)
            .frame(width: roomWidth * s, alignment: onLeft ? .leading : .trailing)
            .offset(y: max(4, look.at.y - 34) * s)
            .opacity(into < 1.4 ? (into - 1) / 0.4 : (into > 5.6 ? (6 - into) / 0.4 : 1))
            .accessibilityHidden(true)
        }
    }

    /// UI tests that audit the screen pass `-stillRoom`, so a wandering cat doesn't keep the audit from finishing.
    static let stillForTests = ProcessInfo.processInfo.arguments.contains("-stillRoom")

    /// Little pixel hearts floating up from the cat, one after another.
    @ViewBuilder
    private func hearts(at s: CGFloat, elapsed: TimeInterval?, spot: CGPoint? = nil, flipped: Bool = false) -> some View {
        let at = spot ?? catPosition
        let y = pose == .sitting ? catPosition.y : at.y
        let purr = reaction?.kind == .purr
        // A treat drops in from above first, then gets munched.
        if !purr, let elapsed, elapsed < 0.6 {
            Image(systemName: "fish.fill")
                .font(.system(size: 9 * s * 2))
                .foregroundStyle(Color(hex: 0x4A86C8))
                .offset(x: (at.x + 40) * s, y: (y - 40 + CGFloat(elapsed / 0.6) * 44) * s)
                .accessibilityHidden(true)
        }
        if !purr, let elapsed, elapsed >= 0.6, elapsed < 1.6 {
            Text("nom")
                .font(.pixel(10 * s * 2, relativeTo: .caption))
                .foregroundStyle(Theme.ink2)
                .offset(x: (at.x + 66) * s, y: (y + 2 - CGFloat((elapsed - 0.6) * 10)) * s)
                .accessibilityHidden(true)
        }
        // The bond it added, floating up.
        if let gain = reaction?.bondGain, gain > 0, let elapsed, elapsed > 0.2, elapsed < 2.0 {
            Text("+\(gain) heart")
                .font(.pixel(9 * s * 2, relativeTo: .caption))
                .foregroundStyle(Color(hex: 0xC2334D))
                .padding(.horizontal, 3 * s)
                .background(Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 3 * s))
                .offset(x: (at.x - 34) * s, y: (y - 4 - CGFloat(elapsed) * 12) * s)
                .opacity(elapsed > 1.6 ? (2.0 - elapsed) / 0.4 : 1)
                .accessibilityHidden(true)
        }
        // Plenty of hearts for a pet, big and rising high around the head, so it's plain the cat loves it
        // (Alvin: make the hearts obvious). Treats get a couple.
        let count = purr ? 9 : 2
        let delay = purr ? 0.0 : 0.7
        let headX = at.x + (flipped ? 4.5 : 12) * 4
        ForEach(0..<count, id: \.self) { i in
            let local = (elapsed ?? 0.6) - delay - Double(i) * 0.2
            if local >= 0, local < 1.6 {
                // Spread either side of the head and drift as they rise.
                let side: CGFloat = purr ? CGFloat((i * 17) % 60) - 30 : CGFloat((i * 13) % 34) + 30 - (headX - at.x)
                PixelSprite(grid: IdleAnimation.heart, coat: coat, scale: (purr ? (i % 3 == 0 ? 3.5 : 2.5) : (i % 2 == 0 ? 2 : 1.5)) * s)
                    .scaleEffect(local < 0.2 ? 0.4 + local * 3 : 1)
                    .opacity(elapsed == nil ? 1 : min(1, (1.6 - local) / 0.5))
                    .offset(x: (headX - 8 + side + CGFloat(sin(local * 5 + Double(i))) * 5) * s,
                            y: (catPosition.y - 16 - CGFloat(local) * 48) * s)
                    .accessibilityHidden(true)
            }
        }
    }



    var rects: [PixelRect] {
        switch room {
        case .kitchen: return SceneArt.kitchen
        case .bedroom: return SceneArt.bedroom
        case .bathroom: return SceneArt.bathroom
        case .attic: return SceneArt.attic
        case .livingRoom:
            var base = evening ? SceneArt.livingRoomEvening : SceneArt.livingRoomDay
            for kind in [FindKind.fish, .yarn, .leaf] where shelf.contains(kind) {
                base += SceneArt.shelfItems[kind] ?? []
            }
            base += SceneArt.corkboard(notes: corkboardNotes)
            for item in furniture { base += item.pixels }
            return wall.paint(base) + decor
        }
    }

    private var grid: [String] {
        switch pose {
        case .sitting: return SpriteGrids.sit
        case .walking: return SpriteGrids.walk
        case .sleeping: return SpriteGrids.sleep
        }
    }

    /// Where Mochi stands in each room, on the 320 x 240 grid.
    private var catPosition: CGPoint {
        switch (room, pose) {
        case (.bedroom, .sleeping): return CGPoint(x: 66, y: 108)
        case (.bedroom, _): return CGPoint(x: 120, y: 160)
        case (.kitchen, .walking): return CGPoint(x: 150, y: 156)
        case (.kitchen, _): return CGPoint(x: 150, y: 152)
        case (.attic, .sleeping): return CGPoint(x: 190, y: 150)
        case (.bathroom, _): return CGPoint(x: 90, y: 156)
        case (.attic, _): return CGPoint(x: 120, y: 156)
        case (_, .sleeping): return CGPoint(x: 112, y: 176)
        default: return CGPoint(x: 112, y: 152)
        }
    }
}

/// Under the scene: arrows to move between rooms, where you are, where Mochi is, and the House button.
struct RoomBar: View {
    var rooms: [RoomKind]
    @Binding var current: RoomKind
    var mochiRoom: RoomKind
    var catName: String
    var onHouse: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if rooms.count > 1 {
                arrow(systemName: "chevron.left", label: String(localized: "Previous room"), offset: -1)
            }
            VStack(spacing: 4) {
                Text(current.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                HStack(spacing: 4) {
                    ForEach(rooms, id: \.self) { room in
                        Capsule().fill(room == current ? Theme.ink : Theme.cardBorder)
                            .frame(width: room == current ? 14 : 6, height: 6)
                    }
                }
                .accessibilityHidden(true)
                Text(statusLine).font(.caption).foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text(rooms.count > 1 ? spokenPosition : ""))
            if rooms.count > 1 {
                arrow(systemName: "chevron.right", label: String(localized: "Next room"), offset: 1)
            }
            Button(action: onHouse) {
                Label("House", systemImage: "house")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.cream)
                    .padding(.horizontal, 14)
                    .frame(minHeight: Theme.touch)
                    .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(6)
        .background(Theme.tabBar, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.tabBorder, lineWidth: 1))
    }

    private var index: Int { rooms.firstIndex(of: current) ?? 0 }

    private var statusLine: String {
        if rooms.count == 1 { return String(localized: "Your only room so far") }
        // The dots already show which room this is, so the line just says where your cat is.
        if current == mochiRoom { return String(localized: "\(catName) is here") }
        return String(localized: "\(catName) is in the \(mochiRoom.displayName.lowercased())")
    }

    /// VoiceOver can't see the dots, so it still hears the position.
    private var spokenPosition: String {
        String(localized: "Room \(index + 1) of \(rooms.count)")
    }

    private func arrow(systemName: String, label: String, offset: Int) -> some View {
        Button {
            let next = index + offset
            if rooms.indices.contains(next) { withAnimation(.easeInOut(duration: 0.2)) { current = rooms[next] } }
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: Theme.touch, height: Theme.touch)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.cardBorder, lineWidth: 1))
        }
        .disabled(!rooms.indices.contains(index + offset))
        .accessibilityLabel(Text(label))
    }
}

/// Small idle touches. Eyes close by turning the eye pixels into fur for one frame.
enum IdleAnimation {
    @MainActor private static var blinkCache: [[String]: [String]] = [:]

    @MainActor
    static func blinking(_ grid: [String]) -> [String] {
        if let cached = blinkCache[grid] { return cached }
        let closed = grid.map { $0.replacingOccurrences(of: "e", with: "z") }
        blinkCache[grid] = closed
        return closed
    }

    @MainActor private static var happyCache: [[String]: [String]] = [:]

    /// Eyes closed as a dark line: a content, purring cat.
    @MainActor
    static func happy(_ grid: [String]) -> [String] {
        if let cached = happyCache[grid] { return cached }
        let closed = grid.map { $0.replacingOccurrences(of: "e", with: "z") }
        happyCache[grid] = closed
        return closed
    }

    /// A tiny heart in the coat's pink.
    static let heart = ["pp.pp", "ppppp", ".ppp.", "..p.."]

    /// The walking legs mid-stride, to alternate with SpriteGrids.walk.
    static let walkB: [String] = Array(SpriteGrids.walk.prefix(10)) + [
        ".....oo.....oo......",
        "....o..o...o..o.....",
        "...c...c..c...c.....",
    ]

}

/// A "z" drawn in pixels: a top bar, a staircase down to the left, and a bottom bar, on a 5 by 5 grid.
struct PixelZ: View {
    let size: CGFloat
    let colour: Color

    var body: some View {
        let cell = size
        let cells: [(Int, Int)] = (0..<5).map { ($0, 0) } + [(3, 1), (2, 2), (1, 3)] + (0..<5).map { ($0, 4) }
        ZStack(alignment: .topLeading) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, c in
                Rectangle().fill(colour)
                    .frame(width: cell, height: cell)
                    .offset(x: CGFloat(c.0) * cell, y: CGFloat(c.1) * cell)
            }
        }
        .frame(width: cell * 5, height: cell * 5, alignment: .topLeading)
    }
}

/// The living touches in a room, drawn over the room's picture at a moment in time (Alvin: animate the scene where it
/// makes sense). All from the clock, so every screen agrees:
/// - the sky in the window follows the time (day, night, or a made-up rainy afternoon), with stars twinkling after dark,
///   rain running down the glass, and now and then a bird flying past by day;
/// - from 6 to 10am a beam of sunlight falls from the window across the floor, with dust drifting in it;
/// - the kitchen stove steams at breakfast and dinner; the bathroom tap drips and the bath bubbles; the attic's string
///   lights glow and twinkle in the evening; a lantern, if you've put one up, flickers warmly in the evening.
struct RoomAmbience: View {
    let room: RoomKind
    let furniture: [Furniture]
    let date: Date
    let s: CGFloat
    /// The room art's own evening (the living room draws a night window from 7pm).
    let evening: Bool
    /// Dark outside: evening or bedtime.
    let dark: Bool

    private struct Window {
        var glass: CGRect
        var bars: [CGRect]
        var barColour: UInt32
        /// What the room's art already shows in the glass: nil when it follows the evening (the living room).
        var artIsNight: Bool?
        /// Where the sunbeam lands, and which way it leans (into the room).
        var floorY: CGFloat
    }

    private var window: Window {
        switch room {
        case .livingRoom:
            return Window(glass: CGRect(x: 24, y: 28, width: 74, height: 66),
                          bars: [CGRect(x: 59, y: 28, width: 4, height: 66), CGRect(x: 24, y: 59, width: 74, height: 4)],
                          barColour: 0x8A5A3A, artIsNight: nil, floorY: 226)
        case .kitchen:
            return Window(glass: CGRect(x: 140, y: 34, width: 64, height: 42),
                          bars: [CGRect(x: 170, y: 34, width: 4, height: 42)], barColour: 0x8A5A3A, artIsNight: false, floorY: 222)
        case .bedroom:
            return Window(glass: CGRect(x: 220, y: 28, width: 74, height: 66),
                          bars: [CGRect(x: 255, y: 28, width: 4, height: 66), CGRect(x: 220, y: 59, width: 74, height: 4)],
                          barColour: 0x8A5A3A, artIsNight: true, floorY: 226)
        case .bathroom:
            return Window(glass: CGRect(x: 134, y: 44, width: 52, height: 62), bars: [], barColour: 0x8A5A3A,
                          artIsNight: false, floorY: 222)
        case .attic:
            return Window(glass: CGRect(x: 144, y: 28, width: 32, height: 32),
                          bars: [CGRect(x: 158, y: 28, width: 4, height: 32), CGRect(x: 144, y: 42, width: 32, height: 4)],
                          barColour: 0x6E4529, artIsNight: false, floorY: 222)
        }
    }

    var body: some View {
        Canvas { context, _ in draw(&context) }
    }

    private func r(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX * s, y: rect.minY * s, width: rect.width * s, height: rect.height * s)
    }

    private func fill(_ context: inout GraphicsContext, _ rect: CGRect, _ rgb: UInt32, _ opacity: Double = 1) {
        context.fill(Path(r(rect)), with: .color(Color(hex: rgb).opacity(opacity)))
    }

    private func frac(_ x: Double) -> Double { x - x.rounded(.down) }

    private func draw(_ context: inout GraphicsContext) {
        let t = date.timeIntervalSinceReferenceDate
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = Double(parts.hour ?? 12) + Double(parts.minute ?? 0) / 60
        let raining = MadeUpWeather.isRaining(at: date)
        let w = window
        let g = w.glass

        // The sky in the glass, when the art doesn't already show it.
        let artNight = w.artIsNight ?? evening
        let wanted: UInt32? = raining && !dark ? 0x9AA6B2 : (dark != artNight ? (dark ? 0x2B3A67 : 0xBFE3F5) : nil)
        if let wanted {
            fill(&context, g, wanted)
            if !dark && !raining { fill(&context, CGRect(x: g.minX + 6, y: g.minY + 10, width: 14, height: 5), 0xFFFFFF) }
            for bar in w.bars { fill(&context, bar, w.barColour) }
        }

        var glass = context
        glass.clip(to: Path(r(g)))
        if dark && !raining {
            // A few stars, each twinkling in its own time.
            for i in 0..<5 {
                let x = g.minX + 4 + CGFloat(frac(Double(i) * 0.613 + 0.17)) * (g.width - 8)
                let y = g.minY + 4 + CGFloat(frac(Double(i) * 0.379 + 0.41)) * (g.height - 8)
                let glow = 0.35 + 0.65 * abs(sin(t * (0.6 + Double(i) * 0.23) + Double(i) * 1.7))
                fill(&glass, CGRect(x: x, y: y, width: 2, height: 2), 0xFFFFFF, glow)
            }
        }
        if raining {
            for i in 0..<16 {
                let x = g.minX + CGFloat(frac(Double(i) * 0.37 + t * 0.03)) * g.width
                let y = g.minY + CGFloat(frac(Double(i) * 0.61 + t * 1.4)) * (g.height + 8) - 6
                var line = Path()
                line.move(to: CGPoint(x: x * s, y: y * s))
                line.addLine(to: CGPoint(x: (x - 1.5) * s, y: (y + 5) * s))
                glass.stroke(line, with: .color(.white.opacity(0.7)), lineWidth: max(1, 0.8 * s))
            }
        }
        if !dark && !raining && hour >= 7 && hour < 18 {
            // Now and then a bird flaps past the window.
            let cycle = frac(t / 300) * 300
            if cycle < 3 {
                let p = cycle / 3
                let x = g.minX - 6 + CGFloat(p) * (g.width + 12)
                let y = g.minY + g.height * 0.35 + CGFloat(sin(p * 14)) * 2
                let flap: CGFloat = Int(t * 6) % 2 == 0 ? 2 : -1
                var bird = Path()
                bird.move(to: CGPoint(x: (x - 3) * s, y: (y - flap) * s))
                bird.addLine(to: CGPoint(x: x * s, y: y * s))
                bird.addLine(to: CGPoint(x: (x + 3) * s, y: (y - flap) * s))
                glass.stroke(bird, with: .color(Color(hex: 0x3B2A2A)), lineWidth: max(1, 0.9 * s))
            }
        }

        // Morning sun through the window, across the floor, with dust drifting in it.
        if !raining && hour >= 6 && hour < 10 {
            let p = CGFloat((hour - 6) / 4)
            let lean: CGFloat = room == .attic ? 14 : (g.midX < 160 ? 1 : -1) * (100 - p * 50)
            var beam = Path()
            beam.move(to: CGPoint(x: g.minX * s, y: g.maxY * s))
            beam.addLine(to: CGPoint(x: g.maxX * s, y: g.maxY * s))
            beam.addLine(to: CGPoint(x: (g.maxX + lean) * s, y: w.floorY * s))
            beam.addLine(to: CGPoint(x: (g.minX + lean) * s, y: w.floorY * s))
            beam.closeSubpath()
            let strength = 0.22 * Double(min(1, p * 4, (1 - p) * 4))
            context.fill(beam, with: .color(Color(hex: 0xFFF1C2).opacity(strength)))
            for i in 0..<7 {
                let v = frac(Double(i) * 0.29 + t * 0.012)
                let along = CGFloat(frac(Double(i) * 0.53 + sin(t * 0.3 + Double(i)) * 0.05))
                let y = g.maxY + CGFloat(v) * (w.floorY - g.maxY)
                let x = g.minX + along * g.width + lean * CGFloat(v)
                fill(&context, CGRect(x: x, y: y, width: 1, height: 1), 0xFFFBEA, 0.8 * strength / 0.22)
            }
        }
        if raining {
            fill(&context, CGRect(x: 0, y: 0, width: 320, height: 240), 0x6E7A8A, 0.1)
        }

        switch room {
        case .kitchen where (hour >= 6 && hour < 10) || (hour >= 17 && hour < 20):
            // Steam from the stove at breakfast and dinner.
            for (bx, offset) in [(45.0, 0.0), (83.0, 0.5)] {
                for i in 0..<3 {
                    let p = frac(t / 3 + Double(i) / 3 + offset)
                    let radius = 2 + p * 4
                    let x = bx + sin(p * 6 + Double(i)) * 3
                    let y = 88 - p * 24
                    context.fill(Path(ellipseIn: r(CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))),
                                 with: .color(.white.opacity((1 - p) * 0.55)))
                }
            }
        case .bathroom:
            // The tap drips now and then, and the bath bubbles.
            let drip = frac(t / 5) * 5
            if drip < 0.5 {
                fill(&context, CGRect(x: 159, y: 118 + drip / 0.5 * 6, width: 2, height: 3), 0x9ED6F0)
            }
            for i in 0..<4 {
                let p = frac(t / 4 + Double(i) / 4)
                let radius = 1.5 + p * 1.5
                let x = 214 + Double(i) * 22 + sin(p * 5 + Double(i)) * 2
                let y = 145 - p * 16
                context.stroke(Path(ellipseIn: r(CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))),
                               with: .color(.white.opacity(1 - p)), lineWidth: max(1, 0.6 * s))
            }
        case .attic where dark || hour >= 17:
            // String lights glowing along the beam, each twinkling in turn.
            let bulbs: [(Double, Double)] = [(100, 104), (114, 100), (128, 104), (142, 100), (156, 104), (170, 100),
                                             (184, 104), (198, 100), (212, 104), (226, 100)]
            for (i, b) in bulbs.enumerated() {
                let glow = 0.25 + 0.3 * (0.5 + 0.5 * sin(t * 1.8 + Double(i) * 1.3))
                let c = CGPoint(x: (b.0 + 2) * s, y: (b.1 + 2) * s)
                context.fill(Path(ellipseIn: CGRect(x: c.x - 7 * s, y: c.y - 7 * s, width: 14 * s, height: 14 * s)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE08A).opacity(glow), .clear]),
                                                   center: c, startRadius: 0, endRadius: 7 * s))
            }
        case .livingRoom where dark && furniture.contains(.lantern):
            // A lantern you've hung flickers warmly after dark.
            let glow = 0.22 + 0.06 * sin(t * 7) + 0.04 * sin(t * 3.1)
            let c = CGPoint(x: 125 * s, y: 51 * s)
            context.fill(Path(ellipseIn: CGRect(x: c.x - 30 * s, y: c.y - 30 * s, width: 60 * s, height: 60 * s)),
                         with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD27A).opacity(glow), .clear]),
                                               center: c, startRadius: 0, endRadius: 30 * s))
        default:
            break
        }
    }
}
