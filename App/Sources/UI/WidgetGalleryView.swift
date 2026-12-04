import SwiftUI
import WidgetKit
import MeowtownCore

/// Shows the widgets and the walk Live Activity at their real sizes, with today's numbers.
/// Reached with the `-screen widgets` launch argument, so CI screenshots include them.
struct WidgetGalleryView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let snapshot = WidgetSync.snapshot(from: game) ?? .placeholder
        let attributes = WalkActivityAttributes(catName: snapshot.catName, coatRaw: snapshot.coatRaw)
        let state = WidgetSync.activityState(from: game)
        let coat = Coat(rawValue: snapshot.coatRaw) ?? .calico

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Home Screen").font(.headline).foregroundStyle(.white)
                HStack(spacing: 16) {
                    tile(width: 158, height: 158) { MochiWidgetView(snapshot: snapshot, family: .systemSmall) }
                    Spacer(minLength: 0)
                }
                tile(width: 338, height: 158) { MochiWidgetView(snapshot: snapshot, family: .systemMedium) }

                Text("Lock Screen").font(.headline).foregroundStyle(.white)
                HStack(spacing: 12) {
                    MochiWidgetView(snapshot: snapshot, family: .accessoryCircular)
                        .frame(width: 72, height: 72)
                    MochiWidgetView(snapshot: snapshot, family: .accessoryRectangular)
                        .frame(width: 160, height: 72, alignment: .leading)
                }
                .foregroundStyle(.white)
                MochiWidgetView(snapshot: snapshot, family: .accessoryInline).foregroundStyle(.white)

                Text("Walk on the Lock Screen").font(.headline).foregroundStyle(.white)
                LockScreenWalkView(attributes: attributes, state: state)
                    .background(Theme.cream, in: RoundedRectangle(cornerRadius: 22))

                Text("Dynamic Island").font(.headline).foregroundStyle(.white)
                HStack(spacing: 8) {
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
                    Spacer()
                    Text(WalkText.compact(state)).font(.caption.weight(.semibold)).foregroundStyle(Theme.walk)
                }
                .padding(.horizontal, 14).frame(width: 250, height: 37)
                .background(.black, in: Capsule())
                .frame(maxWidth: .infinity)
                VStack(spacing: 10) {
                    HStack {
                        PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 4)
                        Spacer()
                        Text(state.steps.formatted()).font(.title3.weight(.bold)).foregroundStyle(.white)
                    }
                    IslandBottomView(attributes: attributes, state: state).foregroundStyle(.white)
                }
                .padding(18)
                .background(.black, in: RoundedRectangle(cornerRadius: 40))
            }
            .padding(20)
        }
        .background(LinearGradient(colors: [Color(red: 0.36, green: 0.42, blue: 0.62), Color(red: 0.55, green: 0.45, blue: 0.6)],
                                   startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func tile<Content: View>(width: CGFloat, height: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(width: width, height: height)
            .background(Theme.cream, in: RoundedRectangle(cornerRadius: 22))
    }
}
