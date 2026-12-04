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
/// With the iPhone Duo SDK (Xcode 27.1, iOS 27.1) this reads `GeometryProxy.reservedRegions(kind: .division)`.
/// The app is built with Xcode 26 until the CI runners have 27.1, so for now the real fold is not read and
/// the Duo shows the phone layout. In debug builds, `-duoOpen` frames the app at the open Duo's size with a
/// fold down the middle, so the open layouts can be tested and screenshotted on an iPad simulator.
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
            content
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
