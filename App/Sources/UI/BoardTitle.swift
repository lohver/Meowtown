import SwiftUI

/// The board's header for pushed screens: the round back button, then a small line above a pixel title,
/// on the left (V1 Friends, N1 Activity, N2 Me, B3 History, W2 Dress up). The navigation title stays set,
/// so VoiceOver, the back menu and UI tests still see it; only the centred system title is replaced.
struct BoardTitle: ViewModifier {
    var title: Text
    var kicker: Text?

    func body(content: Content) -> some View {
        let base = content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        if #available(iOS 26, *) {
            base.toolbar {
                ToolbarItem(placement: .principal) { hidden }
                    .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .topBarLeading) { label }
                    .sharedBackgroundVisibility(.hidden)
            }
        } else {
            base.toolbar {
                ToolbarItem(placement: .principal) { hidden }
                ToolbarItem(placement: .topBarLeading) { label }
            }
        }
    }

    /// Stands in for the centred system title, which the board doesn't have.
    private var hidden: some View {
        Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let kicker {
                kicker
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
            }
            title
                .font(.pixel(22))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
        // A toolbar item is offered very little width, which cut "Friends" to "Frie...". Take the size it needs.
        .fixedSize()
    }
}

extension View {
    /// Use instead of `navigationTitle` on pushed screens, so every screen has the board's header.
    func boardTitle(_ title: Text, kicker: Text? = nil) -> some View {
        modifier(BoardTitle(title: title, kicker: kicker))
    }
}
