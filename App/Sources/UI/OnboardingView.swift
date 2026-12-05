import SwiftUI
import MeowtownCore

/// First open: Colin welcomes you, you name and choose your kitten, then allow step access and notifications.
struct OnboardingView: View {
    @Environment(GameStore.self) private var game
    @State private var step: Step = DemoOptions.screen == "notifyOnboarding" ? .notifications : .welcome
    @State private var name = ""
    @State private var sex: CatSex? = nil
    @State private var coat: Coat = .calico
    @State private var isWorking = false
    @State private var errorMessage: String?

    enum Step { case welcome, health, notifications }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                switch step {
                case .welcome: welcome
                case .health: health
                case .notifications: notifications
                }
            }
            .padding(20)
        }
        .background(Theme.cream)
        .scrollDismissesKeyboard(.interactively)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Meowtown").font(.pixel(30)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            HStack(alignment: .bottom, spacing: 12) {
                PixelSprite(grid: SpriteGrids.colinSit, coat: .ginger, scale: 5, eyes: Colin.eyes)
                    .accessibilityLabel(Text("Colin, a ginger cat with orange eyes"))
                PixelSprite(grid: SpriteGrids.sit, coat: coat, scale: 3)
                    .accessibilityLabel(Text("Your kitten"))
            }
            SpeechBubble(text: String(localized: "Hi, I'm Colin. A little kitten has turned up at your door. Will you look after this little one?"))

            VStack(alignment: .leading, spacing: 6) {
                Text("Name your kitten").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink2)
                TextField(String(localized: "Mochi"), text: $name)
                    .textInputAutocapitalization(.words)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.cardBorder, lineWidth: 1.5))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Your kitten is a").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink2)
                Picker(String(localized: "Your kitten is a"), selection: $sex) {
                    Text("Girl").tag(Optional(CatSex.girl))
                    Text("Boy").tag(Optional(CatSex.boy))
                    Text("Rather not say").tag(Optional(CatSex.ratherNotSay))
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Pick a coat").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink2)
                HStack(spacing: 10) {
                    ForEach(Coat.starters, id: \.self) { option in
                        Button { coat = option } label: {
                            VStack(spacing: 6) {
                                PixelSprite(grid: SpriteGrids.head, coat: option, scale: 5)
                                Text(option.displayName).font(.footnote).foregroundStyle(Theme.ink)
                            }
                            .frame(maxWidth: .infinity, minHeight: 76)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(coat == option ? Theme.ink : .clear, lineWidth: 2))
                        }
                        .accessibilityLabel(Text(option.displayName))
                        .accessibilityAddTraits(coat == option ? .isSelected : [])
                    }
                }
            }

            Text("Meowtown reads your steps from Apple Health. Your step counts stay on your phone.")
                .font(.footnote).foregroundStyle(Theme.ink2)

            Button("Adopt \(displayName)") { step = .health }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(sex == nil)
                .opacity(sex == nil ? 0.5 : 1)
        }
    }

    private var health: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("\(displayName) walks when you walk").font(.pixel(26)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text("Meowtown reads your step count from Apple Health. Each step you take fills \(displayName)'s paw meter and sends \(sex?.object ?? "them") off exploring.")
                .foregroundStyle(Theme.ink2)
            VStack(alignment: .leading, spacing: 10) {
                Label("We only read your steps, wheelchair pushes, distance and how fast you run.", systemImage: "heart")
                Label("Your numbers stay on your phone. Friends see \(displayName), not your steps.", systemImage: "lock")
            }
            .font(.subheadline).foregroundStyle(Theme.ink)
            .card()

            if let errorMessage {
                Text(errorMessage).font(.footnote).foregroundStyle(Theme.danger)
            }

            Button {
                Task { await finish() }
            } label: {
                if isWorking { ProgressView().tint(Theme.cream) } else { Text("Continue") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isWorking)

            Text("Apple will ask you to confirm next.").font(.footnote).foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
        }
    }

    private var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "Mochi") : trimmed
    }

    private func finish() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await game.steps.requestAccess()
        } catch {
            // Carry on: the app helps later if steps don't arrive.
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
        step = .notifications
    }

    private var notifications: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Hear when \(displayName) finds something").font(.pixel(26)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            SampleNotification(title: String(localized: "\(displayName) found a fish"),
                               message: String(localized: "2,000 steps so far today. Open Meowtown to see it on the shelf."))
            VStack(alignment: .leading, spacing: 10) {
                Label("No more than 3 a day. You can choose 1 or 5 in Settings.", systemImage: "bell")
                Label("Nothing between 10 pm and 7 am.", systemImage: "moon")
            }
            .font(.subheadline).foregroundStyle(Theme.ink)
            .card()

            Button {
                Task { await adopt(askForNotifications: true) }
            } label: {
                if isWorking { ProgressView().tint(Theme.cream) } else { Text("Allow notifications") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isWorking)

            Button("Not now") { Task { await adopt(askForNotifications: false) } }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(isWorking)
        }
    }

    private func adopt(askForNotifications: Bool) async {
        isWorking = true
        defer { isWorking = false }
        if askForNotifications { _ = await game.notifier.requestAuthorization() }
        await game.adopt(catName: displayName, sex: sex ?? .ratherNotSay, coat: coat)
    }
}

/// A notification drawn the way it looks on the Lock Screen, so people know what they're agreeing to.
struct SampleNotification: View {
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "pawprint.fill")
                .font(.body).foregroundStyle(Theme.cream)
                .frame(width: 38, height: 38)
                .background(Theme.walk, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Meowtown").font(.footnote.weight(.semibold))
                    Spacer()
                    Text("now").font(.footnote).foregroundStyle(Theme.ink2)
                }
                Text(title).font(.subheadline.weight(.semibold))
                Text(message).font(.subheadline)
            }
            .foregroundStyle(Theme.ink)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Example notification: \(title). \(message)"))
    }
}

struct SpeechBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.pixel(16, relativeTo: .body))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.ink, lineWidth: 2))
    }
}

extension Coat {
    var displayName: String {
        switch self {
        case .ginger: return String(localized: "Ginger")
        case .calico: return String(localized: "Calico")
        case .black: return String(localized: "Black")
        case .tuxedo: return String(localized: "Tuxedo")
        case .grey: return String(localized: "Grey")
        case .brown: return String(localized: "Brown")
        case .white: return String(localized: "White")
        case .tabby: return String(localized: "Tabby")
        case .cream: return String(localized: "Cream")
        case .orangeWhite: return String(localized: "Orange and white")
        case .tortie: return String(localized: "Tortoiseshell")
        case .silver: return String(localized: "Silver tabby")
        case .singapura: return String(localized: "Singapura")
        case .pointed: return String(localized: "Siamese points")
        case .blueGrey: return String(localized: "Russian blue")
        case .spotted: return String(localized: "Spotted")
        case .greyWhite: return String(localized: "White and grey")
        }
    }
}
