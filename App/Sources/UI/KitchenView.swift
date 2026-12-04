import SwiftUI
import MeowtownCore

extension Treat {
    var localizedName: String {
        switch self {
        case .fishBiscuit: return String(localized: "Fish biscuit")
        case .seaweedRoll: return String(localized: "Seaweed roll")
        case .flowerCookie: return String(localized: "Flower cookie")
        }
    }

    var withArticle: String {
        switch self {
        case .fishBiscuit: return String(localized: "a fish biscuit")
        case .seaweedRoll: return String(localized: "a seaweed roll")
        case .flowerCookie: return String(localized: "a flower cookie")
        }
    }

    var recipeLine: String {
        let parts = FindKind.allCases.compactMap { kind -> String? in
            guard let n = recipe[kind] else { return nil }
            return "\(n) \(kind.localizedName.lowercased())"
        }
        return ListFormatter.localizedString(byJoining: parts)
    }
}

/// The kitchen: cook treats from spare finds, for your cat or to give to friends.
struct KitchenView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.dismiss) private var dismiss
    @State private var message: String?

    var body: some View {
        let shelf = game.shelf
        let jar = game.treats
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Treats are made from spare finds. Give one to \(game.catName) with Treat, or leave one for a friend.")
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                    ForEach(Treat.allCases, id: \.self) { treat in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(treat.localizedName).font(.headline).foregroundStyle(Theme.ink)
                                Spacer()
                                Text("\(jar.count(of: treat)) in the jar").font(.footnote).foregroundStyle(Theme.ink2)
                            }
                            Text(treat.recipeLine).font(.subheadline).foregroundStyle(Theme.ink)
                            Button {
                                if game.cook(treat) {
                                    message = String(localized: "\(treat.localizedName) is in the jar.")
                                    Haptics.tap()
                                }
                            } label: {
                                Text("Cook \(treat.withArticle)").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .disabled(!treat.canCook(from: shelf))
                            if !treat.canCook(from: shelf) {
                                Text("Needs more spares.").font(.footnote).foregroundStyle(Theme.ink2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                    if let message {
                        Text(message).font(.subheadline).foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("Kitchen"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}
