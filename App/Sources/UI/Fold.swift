import SwiftUI

/// Where the fold is on an open iPhone Duo, in the coordinates of the app's root view.
/// `division` is nil on every other phone, and on the Duo when it's closed. Views use it to keep
/// anything tappable out of the fold (STYLE.md: nothing tappable in the middle 48 points).
struct FoldInfo: Equatable {
    var division: CGRect?

    static let none = FoldInfo(division: nil)

    /// The open Duo's inner screen in points, from Apple's spec (1878 by 2670 pixels at 3x), held wide.
    static let duoOpenSize = CGSize(width: 890, height: 626)
    /// The fold width the layouts keep clear.
    static let width: CGFloat = 48

    var isOpen: Bool { division != nil }
    var foldWidth: CGFloat { division?.width ?? 0 }

    /// The fold from the system's division regions. The open layouts split left and right,
    /// so only a fold running top to bottom counts; held the other way, the phone layout is used.
    static func fold(from frames: [CGRect]) -> FoldInfo {
        guard let frame = frames.first(where: { $0.height > $0.width }) else { return .none }
        // The region can include margins around the hinge; keep the gap the layouts are built for, centred on it.
        let gap = min(max(frame.width, width), width * 1.5)
        return FoldInfo(division: CGRect(x: frame.midX - gap / 2, y: frame.minY, width: gap, height: frame.height))
    }

    /// A vertical fold down the middle of a wide space.
    static func simulated(in size: CGSize) -> FoldInfo {
        guard size.width > size.height else { return .none }
        return FoldInfo(division: CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height))
    }
}

private struct FoldKey: EnvironmentKey {
    static let defaultValue = FoldInfo.none
}

extension EnvironmentValues {
    var fold: FoldInfo {
        get { self[FoldKey.self] }
        set { self[FoldKey.self] = newValue }
    }
}

/// Reads the fold once at the root and hands it down.
///
/// Built with the iPhone Duo SDK (Xcode 27.1 or later, the `DUO_SDK` flag), this reads the real fold with
/// `GeometryProxy.reservedRegions(kind: .division)`. The fold only counts as active while the Duo is partly open,
/// so inactive regions are included: fully open, the fold is still there and nothing tappable should sit on it.
/// Builds made with older Xcode show the phone layout. In debug builds, `-duoOpen` frames the app at the open
/// Duo's size with a fold down the middle, so the open layouts can be tested on an iPad simulator.
struct FoldReader<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        if DemoOptions.simulatesDuo {
            GeometryReader { proxy in
                let size = CGSize(width: min(proxy.size.width, FoldInfo.duoOpenSize.width),
                                  height: min(proxy.size.height, FoldInfo.duoOpenSize.height))
                content
                    .environment(\.fold, .simulated(in: size))
                    .environment(\.horizontalSizeClass, .compact)
                    .frame(width: size.width, height: size.height)
                    .overlay { DuoOutline(fold: .simulated(in: size)) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
            }
        } else {
            #if DUO_SDK
            if #available(iOS 27.1, *) {
                GeometryReader { proxy in
                    let found = FoldInfo.fold(from: proxy.reservedRegions(kind: .division, options: .includeInactive).map(\.frame))
                    if let division = found.division {
                        // The system bar sits down one side of the open Duo, so the fold isn't in the middle of the
                        // space the app gets. The layouts split their width evenly either side of the fold, so give
                        // them a space centred on it: the same width on both sides, the rest left as background.
                        let half = max(0, min(division.minX, proxy.size.width - division.maxX))
                        let width = half * 2 + division.width
                        content
                            .environment(\.fold, FoldInfo(division: CGRect(x: half, y: division.minY,
                                                                          width: division.width, height: division.height)))
                            // The open layouts are built for each half being phone-width, as in the simulated Duo.
                            .environment(\.horizontalSizeClass, .compact)
                            .frame(width: width, height: proxy.size.height)
                            .offset(x: division.midX - width / 2)
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
                            .background(Theme.cream.ignoresSafeArea())
                    } else {
                        content
                    }
                }
            } else {
                content
            }
            #else
            content
            #endif
        }
    }
}

/// A faint line where the fold is, only in the simulated Duo, so screenshots show it.
private struct DuoOutline: View {
    let fold: FoldInfo
    var body: some View {
        if let division = fold.division {
            Rectangle().fill(Color.black.opacity(0.06))
                .frame(width: division.width, height: division.height)
                .position(x: division.midX, y: division.midY)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Lays out two halves either side of the fold, or stacks them on a phone.
struct FoldSplit<Leading: View, Trailing: View>: View {
    @Environment(\.fold) private var fold
    var alignment: VerticalAlignment = .top
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        if fold.isOpen {
            // Each half keeps its width even when one side is empty.
            HStack(alignment: alignment, spacing: fold.foldWidth) {
                ZStack(alignment: .topLeading) { Color.clear.frame(height: 0); leading }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                ZStack(alignment: .topLeading) { Color.clear.frame(height: 0); trailing }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        } else {
            VStack(alignment: .leading, spacing: 14) {
                leading
                trailing
            }
        }
    }
}

// MARK: - Side panels

private struct PanelCloseKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
    /// Set inside a side panel on the open Duo; closes it.
    var panelClose: (() -> Void)? {
        get { self[PanelCloseKey.self] }
        set { self[PanelCloseKey.self] = newValue }
    }
}

/// Closes whatever the view is shown in: a side panel on the open Duo, otherwise the sheet or pushed screen.
/// Use `@Dismiss private var dismiss` in place of `@Environment(\.dismiss)`.
@propertyWrapper
struct Dismiss: DynamicProperty {
    @Environment(\.dismiss) private var system
    @Environment(\.panelClose) private var panel

    var wrappedValue: () -> Void {
        let panel = panel, system = system
        return { if let panel { panel() } else { system() } }
    }
}

extension View {
    /// A sheet on the phone; a side panel on the trailing half of the open Duo, so the room stays in view.
    func panelSheet<Panel: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Panel) -> some View {
        modifier(PanelSheet(isPresented: isPresented, panel: content))
    }

    /// A sheet on the phone; the whole screen on the open Duo, for screens the board lays out across both halves
    /// (House, Dress up).
    func wholeScreenOnDuo<Screen: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Screen) -> some View {
        modifier(WholeScreenOnDuo(isPresented: isPresented, screen: content))
    }
}

/// Holds the side panel shown on the open Duo. It's drawn at the app's root, outside every screen's
/// navigation, so a panel keeps its own title bar and close button instead of merging into the screen's.
@Observable
final class PanelHost {
    private(set) var content: AnyView?
    private(set) var ownerID: UUID?

    func show(_ view: AnyView, owner: UUID) {
        content = view
        ownerID = owner
    }

    func clear(owner: UUID) {
        guard ownerID == owner else { return }
        content = nil
        ownerID = nil
    }
}

/// Draws the current side panel over the trailing half, clear of the fold.
struct PanelOverlay: View {
    @Environment(\.fold) private var fold
    @Environment(PanelHost.self) private var host

    var body: some View {
        if let division = fold.division, let content = host.content {
            content
                .frame(width: division.minX)
                .frame(maxHeight: .infinity)
                .background(Theme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: .black.opacity(0.12), radius: 12, x: -2)
                .transition(.move(edge: .trailing))
                .accessibilityAddTraits(.isModal)
        }
    }
}

private struct WholeScreenOnDuo<Screen: View>: ViewModifier {
    @Environment(\.fold) private var fold
    @Binding var isPresented: Bool
    let screen: () -> Screen

    func body(content: Content) -> some View {
        if fold.isOpen {
            content.fullScreenCover(isPresented: $isPresented) {
                screen().environment(\.panelClose, nil).environment(\.fold, fold)
            }
        } else {
            content.sheet(isPresented: $isPresented) {
                screen().environment(\.panelClose, nil)
                    .presentationBackground(Theme.cream)
            }
        }
    }
}

private struct PanelSheet<Panel: View>: ViewModifier {
    @Environment(\.fold) private var fold
    @Environment(PanelHost.self) private var host: PanelHost?
    @State private var id = UUID()
    @Binding var isPresented: Bool
    let panel: () -> Panel

    func body(content: Content) -> some View {
        if fold.isOpen, let host {
            content
                .onChange(of: isPresented, initial: true) { _, shown in
                    if shown {
                        let close: () -> Void = { withAnimation(.easeOut(duration: 0.2)) { isPresented = false } }
                        withAnimation(.easeOut(duration: 0.2)) {
                            host.show(AnyView(panel().environment(\.panelClose, close)), owner: id)
                        }
                    } else {
                        withAnimation(.easeOut(duration: 0.2)) { host.clear(owner: id) }
                    }
                }
                .onDisappear { host.clear(owner: id) }
        } else {
            content.sheet(isPresented: $isPresented) {
                panel().environment(\.panelClose, nil)
                    .presentationBackground(Theme.cream)
            }
        }
    }
}
