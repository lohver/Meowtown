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
}

/// A short reaction in the room after a pet or a treat. Lives here because the widget shares this file.
struct CatReaction: Equatable {
    enum Kind { case purr, munch }
    var kind: Kind
    var at: Date
    /// How long the reaction shows in the room.
    static let duration: TimeInterval = 2.4
    func isShowing(at date: Date) -> Bool { date.timeIntervalSince(at) < Self.duration }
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
                if room == .livingRoom, corkboardNotes > 0, let onCorkboard {
                    Button(action: onCorkboard) {
                        Rectangle().fill(Color.clear).contentShape(Rectangle())
                    }
                    .frame(width: 92 * s, height: 48 * s)
                    .offset(x: 204 * s, y: 84 * s)
                }
                if reduceMotion {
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
                    TimelineView(.periodic(from: .now, by: reaction == nil ? 0.25 : 1.0 / 12)) { context in
                        let t = context.date.timeIntervalSinceReferenceDate
                        guestCats(at: s, t: t)
                        if showsCat {
                            if let reaction, reaction.isShowing(at: context.date) {
                                let elapsed = context.date.timeIntervalSince(reaction.at)
                                happyCat(at: s, bob: Int(elapsed / 0.3) % 2 == 0)
                                hearts(at: s, elapsed: elapsed)
                            } else {
                                cat(at: s, blink: t.truncatingRemainder(dividingBy: 4.5) < 0.25, tick: Int(t / 0.75))
                            }
                        }
                    }
                }
            }
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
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

    @ViewBuilder
    private func cat(at s: CGFloat, blink: Bool, tick: Int) -> some View {
        let sprite = blink && pose == .sitting ? IdleAnimation.blinking(grid) : grid
        PixelSprite(grid: sprite, coat: coat, scale: 4 * s, outfits: pose == .sitting ? outfits : [])
            .offset(x: catPosition.x * s, y: catPosition.y * s)
        if pose == .sleeping {
            let rise = CGFloat(tick % 4) * 3
            Text("z")
                .font(.pixel(14 * s * 2, relativeTo: .caption))
                .foregroundStyle(Theme.ink2.opacity(tick % 4 == 3 ? 0.3 : 0.8))
                .offset(x: (catPosition.x + 76) * s, y: (catPosition.y - 14 - rise) * s)
                .accessibilityHidden(true)
        }
    }

    /// Eyes closed in a happy line, bobbing a pixel up and down as the cat purrs or munches.
    @ViewBuilder
    private func happyCat(at s: CGFloat, bob: Bool) -> some View {
        let sprite = pose == .sitting ? IdleAnimation.happy(grid) : grid
        PixelSprite(grid: sprite, coat: coat, scale: 4 * s, outfits: pose == .sitting ? outfits : [])
            .offset(x: catPosition.x * s, y: (catPosition.y - (bob ? 1 : 0)) * s)
    }

    /// Little pixel hearts floating up from the cat, one after another.
    @ViewBuilder
    private func hearts(at s: CGFloat, elapsed: TimeInterval?) -> some View {
        let count = reaction?.kind == .purr ? 3 : 1
        ForEach(0..<count, id: \.self) { i in
            let local = (elapsed ?? 0.6) - Double(i) * 0.45
            if local >= 0, local < 1.5 {
                PixelSprite(grid: IdleAnimation.heart, coat: coat, scale: 2 * s)
                    .opacity(elapsed == nil ? 1 : 1 - local / 1.5)
                    .offset(x: (catPosition.x + 34 + CGFloat(i) * 12) * s,
                            y: (catPosition.y - 8 - CGFloat(local) * 28) * s)
                    .accessibilityHidden(true)
            }
        }
    }

    private var rects: [PixelRect] {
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
        case (.bedroom, .sleeping): return CGPoint(x: 70, y: 112)
        case (.bedroom, _): return CGPoint(x: 120, y: 160)
        case (.kitchen, .walking): return CGPoint(x: 150, y: 156)
        case (.kitchen, _): return CGPoint(x: 150, y: 152)
        case (.attic, .sleeping): return CGPoint(x: 210, y: 158)
        case (.bathroom, _): return CGPoint(x: 90, y: 156)
        case (.attic, _): return CGPoint(x: 120, y: 156)
        case (_, .sleeping): return CGPoint(x: 120, y: 190)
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
        let closed = grid.map { $0.replacingOccurrences(of: "e", with: "b") }
        blinkCache[grid] = closed
        return closed
    }

    @MainActor private static var happyCache: [[String]: [String]] = [:]

    /// Eyes closed as a dark line: a content, purring cat.
    @MainActor
    static func happy(_ grid: [String]) -> [String] {
        if let cached = happyCache[grid] { return cached }
        let closed = grid.map { $0.replacingOccurrences(of: "e", with: "o") }
        happyCache[grid] = closed
        return closed
    }

    /// A tiny heart in the coat's pink.
    static let heart = ["pp.pp", "ppppp", ".ppp.", "..p.."]
}
