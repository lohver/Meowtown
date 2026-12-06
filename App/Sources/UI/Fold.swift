import SwiftUI

/// Where the fold is on an iPhone Duo, in screen (global) coordinates. Global, not a named space on the root:
/// a named space doesn't reach into tab, navigation or full-screen presentations, which then measured against
/// the screen anyway, so the columns missed the fold whenever the root wasn't at the screen's corner.
/// `division` is a fold running top to bottom: the Duo open and held wide, flat or half-open like a book.
/// `crease` is a fold running left to right: the Duo seated on a desk like a small laptop.
/// Both are nil on every other phone and on the Duo when it's closed. Views keep anything tappable off them
/// (STYLE.md: nothing tappable in the middle 48 points).
struct FoldInfo: Equatable {
    var division: CGRect?
    /// The size of the root view, so each side's width is known even when the fold isn't in the middle
    /// (the system bar runs down one side of the open Duo).
    var bounds: CGSize = .zero
    /// Where the root view's top-left corner is on screen.
    var origin: CGPoint = .zero
    /// True while the Duo is partly open (held like a book or seated), not flat.
    var isHalfOpen = false
    var crease: CGRect?
    /// The phone has a fold at all: an open Duo, whichever way it's held and however far it's open. False on other
    /// phones and on a closed Duo. Rules meant only for a phone-like screen (turning sideways for Cosy mode) use it.
    var hasFold = false

    static let none = FoldInfo(division: nil)

    /// The open Duo's inner screen in points, from Apple's spec (1878 by 2670 pixels at 3x), held wide.
    static let duoOpenSize = CGSize(width: 890, height: 626)
    /// The fold width the layouts keep clear.
    static let width: CGFloat = 48

    var isOpen: Bool { division != nil }
    var foldWidth: CGFloat { division?.width ?? 0 }
    /// Width of the left side and the right side of the root view.
    var leadingWidth: CGFloat { division.map { max(0, $0.minX - origin.x) } ?? bounds.width }
    var trailingWidth: CGFloat { division.map { max(0, origin.x + bounds.width - $0.maxX) } ?? bounds.width }
    /// Held like a book: open, upright and partly folded.
    var isBook: Bool { isOpen && isHalfOpen }
    /// Seated on a desk with the fold across the middle.
    var isSeated: Bool { crease != nil }

    /// The fold from the system's division regions, given in the root's own coordinates, turned into screen
    /// coordinates with the root's origin.
    static func fold(from local: [CGRect], active localActive: [CGRect] = [], bounds: CGSize = .zero, origin: CGPoint = .zero) -> FoldInfo {
        let frames = local.map { $0.offsetBy(dx: origin.x, dy: origin.y) }
        let active = localActive.map { $0.offsetBy(dx: origin.x, dy: origin.y) }
        var info = FoldInfo(division: nil, bounds: bounds, origin: origin, isHalfOpen: !active.isEmpty)
        info.hasFold = !frames.isEmpty
        // A fold down the screen only counts when it's near the middle. Held upright, the open Duo can report a
        // tall region near one edge, and taking that for the fold squeezed one side and pushed the screen off the
        // other (Alvin: cut off after turning the open Duo to portrait and back).
        let middle = bounds.width > 0 ? origin.x + bounds.width / 2 : nil
        let nearMiddle: (CGRect) -> Bool = { frame in
            guard let middle else { return true }
            return abs(frame.midX - middle) < bounds.width * 0.15
        }
        if let frame = frames.first(where: { $0.height > $0.width && nearMiddle($0) }) {
            // The region can include margins around the hinge; keep the gap the layouts are built for, centred on it.
            let gap = min(max(frame.width, width), width * 1.5)
            info.division = CGRect(x: frame.midX - gap / 2, y: frame.minY, width: gap, height: frame.height)
        } else if let frame = active.first(where: { $0.width >= $0.height }) {
            let gap = min(max(frame.height, width), width * 1.5)
            info.crease = CGRect(x: frame.minX, y: frame.midY - gap / 2, width: frame.width, height: gap)
        }
        return info
    }

    /// A vertical fold down the middle of a wide space whose corner is at `origin` on screen.
    static func simulated(in size: CGSize, origin: CGPoint = .zero) -> FoldInfo {
        guard size.width > size.height else { return FoldInfo(division: nil, bounds: size, origin: origin) }
        var info = FoldInfo(division: CGRect(x: origin.x + (size.width - width) / 2, y: origin.y, width: width, height: size.height),
                            bounds: size, origin: origin)
        info.hasFold = true
        return info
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
/// so inactive regions are included too: fully open, the fold is still there and nothing tappable should sit on it.
/// The view tree is the same whether the Duo is open or closed, so screens keep their state as it opens and closes.
/// In debug builds, `-duoOpen` frames the app at the open Duo's size with a fold down the middle.
struct FoldReader<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var simulatedOrigin: CGPoint = .zero

    var body: some View {
        if DemoOptions.simulatesDuo {
            GeometryReader { proxy in
                let size = CGSize(width: min(proxy.size.width, FoldInfo.duoOpenSize.width),
                                  height: min(proxy.size.height, FoldInfo.duoOpenSize.height))
                content
                    .environment(\.fold, .simulated(in: size, origin: simulatedOrigin))
                    .environment(\.horizontalSizeClass, .compact)
                    .frame(width: size.width, height: size.height)
                    .overlay { DuoOutline(fold: .simulated(in: size)) }
                    // Where the Duo-sized frame actually landed on screen, measured after layout.
                    .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { simulatedOrigin = $0 }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
            }
        } else {
            GeometryReader { proxy in
                // The origin read with the regions, in the same layout pass, so the two always agree.
                let fold = Self.read(proxy, origin: proxy.frame(in: .global).origin)
                content
                    .environment(\.fold, fold)
                    // Each half of the open Duo is about phone-width, so the halves use the phone's size class.
                    .environment(\.horizontalSizeClass, fold.isOpen ? UserInterfaceSizeClass.compact : sizeClass)
            }
        }
    }

    private static func read(_ proxy: GeometryProxy, origin: CGPoint) -> FoldInfo {
        #if DUO_SDK
        if #available(iOS 27.1, *) {
            let all = proxy.reservedRegions(kind: .division, options: .includeInactive).map(\.frame)
            let active = proxy.reservedRegions(kind: .division).map(\.frame)
            return FoldInfo.fold(from: all, active: active, bounds: proxy.size, origin: origin)
        }
        #endif
        return FoldInfo(division: nil, bounds: proxy.size, origin: origin)
    }
}

/// Two columns either side of the fold: the leading one ends where the fold starts and the trailing one starts
/// where it ends, wherever the fold is. Stacks them on a phone.
struct FoldColumns<Leading: View, Trailing: View>: View {
    @Environment(\.fold) private var fold
    var alignment: VerticalAlignment = .top
    var stackSpacing: CGFloat = 14
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    @State private var frame: CGRect = .zero

    var body: some View {
        if let division = fold.division {
            let widths = Self.widths(frame: frame, division: division)
            VStack(alignment: .leading, spacing: 0) {
                // Measures the space the columns may use: a zero-height strip as wide as offered. Measuring the
                // columns themselves fed their own width back in, so after the Duo turned to portrait and back the
                // columns kept a stale, too-wide size and the screen slid off to the left (Alvin's screenshot).
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 0)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
                HStack(alignment: alignment, spacing: division.width) {
                    ZStack(alignment: .topLeading) { Color.clear.frame(height: 0); leading }
                        .frame(width: widths?.0, alignment: .topLeading)
                        .frame(maxWidth: widths == nil ? .infinity : nil, alignment: .topLeading)
                    ZStack(alignment: .topLeading) { Color.clear.frame(height: 0); trailing }
                        .frame(width: widths?.1, alignment: .topLeading)
                        .frame(maxWidth: widths == nil ? .infinity : nil, alignment: .topLeading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // A turn starts the measuring again, so nothing from the old shape carries over.
            .onChange(of: fold.bounds) { frame = .zero }
        } else {
            VStack(alignment: .leading, spacing: stackSpacing) {
                leading
                trailing
            }
        }
    }

    /// The two widths that put the gap exactly on the fold, given where this view sits.
    static func widths(frame: CGRect, division: CGRect) -> (CGFloat, CGFloat)? {
        guard frame.width > 0, division.minX > frame.minX, division.maxX < frame.maxX else { return nil }
        return (division.minX - frame.minX, frame.maxX - division.maxX)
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

/// On a seated Duo, keeps a view (such as the room) above the crease by shrinking it to fit.
struct AboveCrease: ViewModifier {
    @Environment(\.fold) private var fold
    @State private var top: CGFloat?

    func body(content: Content) -> some View {
        content
            .frame(maxHeight: maxHeight)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top = $0 }
    }

    private var maxHeight: CGFloat? {
        guard let crease = fold.crease, let top, top < crease.minY else { return nil }
        return max(120, crease.minY - top - 8)
    }
}

/// On a seated Duo, an empty gap so what follows starts below the crease. Nothing on a phone.
struct CreaseGap: View {
    @Environment(\.fold) private var fold
    @State private var top: CGFloat?

    var body: some View {
        Color.clear
            .frame(height: height)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top = $0 }
            .accessibilityHidden(true)
    }

    private var height: CGFloat {
        guard let crease = fold.crease, let top, top < crease.maxY else { return 0 }
        return crease.maxY + 8 - top
    }
}

extension View {
    func aboveCrease() -> some View { modifier(AboveCrease()) }
}

/// Lays out two halves either side of the fold, or stacks them on a phone.
struct FoldSplit<Leading: View, Trailing: View>: View {
    var alignment: VerticalAlignment = .top
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        FoldColumns(alignment: alignment) { leading } trailing: { trailing }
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
        if fold.isOpen, let content = host.content {
            content
                .frame(width: fold.trailingWidth)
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
