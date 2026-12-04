import SwiftUI
import MeowtownCore

/// Mochi's diary: one card per day, with Mochi cam pictures and a few lines in her words.
struct DiaryView: View {
    @Environment(GameStore.self) private var game
    @State private var showingCam = false

    var body: some View {
        let days = game.recentDays(30).reversed().filter { $0.steps > 0 || !$0.findKinds.isEmpty }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if days.isEmpty {
                    VStack(spacing: 12) {
                        PixelSprite(grid: SpriteGrids.sit, coat: game.player?.coat ?? .calico, scale: 6)
                        Text("\(game.catName)'s diary starts with your first walk together.")
                            .foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(.top, 60)
                }
                ForEach(Array(days), id: \.day) { day in
                    DiaryCard(day: day, catName: game.catName)
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
        .navigationTitle(Text("\(game.catName)'s diary"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showingCam = true } label: { Image(systemName: "camera") }
                    .accessibilityLabel(Text("Mochi cam"))
            }
        }
        .navigationDestination(isPresented: $showingCam) { MochiCamView() }
    }
}

struct DiaryCard: View {
    let day: DayRecord
    let catName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.pixel(17, relativeTo: .headline)).foregroundStyle(Theme.ink)
            HStack(spacing: 12) {
                ForEach(Array(MochiCam.pictures(for: day).prefix(2).enumerated()), id: \.offset) { i, picture in
                    Polaroid(picture: picture, tilt: i == 0 ? -1.5 : 1.5)
                }
            }
            ForEach(lines, id: \.self) { line in
                Text(line).font(.pixel(15, relativeTo: .body)).foregroundStyle(Theme.ink)
            }
            Text("\(day.steps.formatted()) steps, \(day.findKinds.count) finds").font(.footnote).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    private var lines: [String] {
        let seed = Calendar.current.component(.weekday, from: day.day)
        return DiaryWriter.lines(for: .init(steps: day.steps, goal: day.goalTarget, finds: day.findKinds, weekdaySeed: seed))
    }
}

/// Pictures Mochi takes herself at moments that matter.
enum MochiCam {
    struct Picture: Hashable {
        let art: [PixelRect]
        let caption: String
    }

    static func pictures(for day: DayRecord) -> [Picture] {
        var list: [Picture] = []
        if let first = day.findKinds.first {
            list.append(Picture(art: SceneArt.mochiCamPond, caption: String(localized: "Found \(first.displayName.lowercased())")))
        }
        list.append(Picture(art: SceneArt.mochiCamHome, caption: String(localized: "Home again")))
        return list
    }
}

struct Polaroid: View {
    let picture: MochiCam.Picture
    var tilt: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let image = SceneCache.image(picture.art, width: SceneArt.mochiCamWidth, height: SceneArt.mochiCamHeight) {
                Image(decorative: image, scale: 1).interpolation(.none).resizable().aspectRatio(4 / 3, contentMode: .fit)
            }
            Text(picture.caption).font(.pixel(12, relativeTo: .caption)).foregroundStyle(Theme.ink)
        }
        .padding(6)
        .background(Color.white)
        .overlay(Rectangle().strokeBorder(Theme.cardBorder, lineWidth: 1))
        .rotationEffect(.degrees(tilt))
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel(Text("Mochi cam picture: \(picture.caption)"))
    }
}

struct MochiCamView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let pictures = game.recentDays(60).reversed().flatMap { MochiCam.pictures(for: $0) }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pictures \(game.catName) takes \(game.player?.sex.reflexive ?? "themselves") when something happens.")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 18) {
                    ForEach(Array(pictures.enumerated()), id: \.offset) { i, picture in
                        Polaroid(picture: picture, tilt: i % 2 == 0 ? -2 : 1.5)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
        .navigationTitle(Text("Mochi cam"))
    }
}
