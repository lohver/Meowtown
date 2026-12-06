import SwiftUI
import MeowtownCore

/// Mochi's diary: one card per day, with Mochi cam pictures and a few lines in her words.
struct DiaryView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @State private var showingCam = false

    var body: some View {
        let days = Array(game.recentDays(30).reversed().filter { $0.steps > 0 || !$0.findKinds.isEmpty })
        Group {
            if fold.isOpen, !days.isEmpty {
                // Held like a book (or open flat): one day per two-page spread.
                DiaryBook(days: days, catName: game.catName)
            } else {
                list(days)
            }
        }
        .background(Theme.cream)
        .boardTitle(Text("\(game.catName)'s diary"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showingCam = true } label: { Image(systemName: "camera") }
                    .accessibilityLabel(Text("Mochi cam"))
            }
        }
        .navigationDestination(isPresented: $showingCam) { MochiCamView() }
    }

    private func list(_ days: [DayRecord]) -> some View {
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
                ForEach(days, id: \.day) { day in
                    DiaryCard(day: day, catName: game.catName)
                }
            }
            .padding(16)
        }
    }
}

/// The diary as a book on the open Duo (board, poses 2): that day's Mochi cam pictures on the left page,
/// the journal on the right, and page buttons in the outer corners, never on the fold.
struct DiaryBook: View {
    let days: [DayRecord]
    let catName: String
    /// 0 is the newest day.
    @State private var page = 0

    var body: some View {
        let day = days[min(page, days.count - 1)]
        FoldColumns {
            VStack(alignment: .leading, spacing: 14) {
                Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.pixel(20, relativeTo: .title3)).foregroundStyle(Theme.ink)
                HStack(spacing: 14) {
                    ForEach(Array(MochiCam.pictures(for: day).prefix(2).enumerated()), id: \.offset) { i, picture in
                        Polaroid(picture: picture, tilt: i == 0 ? -2 : 2)
                    }
                }
                Spacer(minLength: 0)
                Button { withAnimation(.easeInOut(duration: 0.25)) { page += 1 } } label: {
                    Label("Earlier", systemImage: "chevron.left").frame(minWidth: Theme.touch, minHeight: Theme.touch)
                }
                .disabled(page >= days.count - 1)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(hex: 0xFFFBF2), in: RoundedRectangle(cornerRadius: 16))
            .padding([.leading, .vertical], 16)
        } trailing: {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(DiaryCard.lines(for: day), id: \.self) { line in
                    Text(line).font(.pixel(17, relativeTo: .body)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("\(day.steps.formatted()) steps, \(day.findKinds.count) finds").font(.footnote).foregroundStyle(Theme.ink2)
                Spacer(minLength: 0)
                HStack {
                    Spacer()
                    Button { withAnimation(.easeInOut(duration: 0.25)) { page -= 1 } } label: {
                        Label("Later", systemImage: "chevron.right").labelStyle(TrailingIconLabel())
                            .frame(minWidth: Theme.touch, minHeight: Theme.touch)
                    }
                    .disabled(page == 0)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(hex: 0xFFFBF2), in: RoundedRectangle(cornerRadius: 16))
            .padding([.trailing, .vertical], 16)
        }
        .tint(Theme.ink)
        .id(day.day)
        .transition(.opacity)
        .accessibilityElement(children: .contain)
    }
}

private struct TrailingIconLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon }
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

    private var lines: [String] { Self.lines(for: day) }

    static func lines(for day: DayRecord) -> [String] {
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
        .boardTitle(Text("Mochi cam"))
    }
}
