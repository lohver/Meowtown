import SwiftUI
import PhotosUI
import MeowtownCore

/// Me: your picture opens this. History, daily goal, privacy, settings and help.
struct MeView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends

    @Environment(\.fold) private var fold
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        Group {
            if fold.isOpen {
                // Open Duo: you, your cat and this week on one side; the full menu on the other.
                FoldColumns {
                    List {
                        profileSection
                        Section { HistoryView.Week() }
                    }
                } trailing: {
                    List { menuSection }
                }
            } else {
                List {
                    profileSection
                    menuSection
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Me"))
    }

    /// Shrinks the chosen photo to a small square so it stays light. It never leaves the phone.
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
        let side: CGFloat = 240
        let scale = max(side / image.size.width, side / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2, width: size.width, height: size.height))
        }
        game.setOwnerPhoto(small.jpegData(compressionQuality: 0.8))
    }

    @ViewBuilder private var profileSection: some View {
            Section {
                HStack(spacing: 14) {
                    // Tap your picture to choose a photo of your own (Alvin).
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            ProfilePicture(size: 60)
                            Image(systemName: "pencil")
                                .font(.caption.weight(.bold)).foregroundStyle(Theme.ink)
                                .frame(width: 22, height: 22)
                                .background(Theme.card, in: Circle())
                                .overlay(Circle().strokeBorder(Theme.cardBorder, lineWidth: 1))
                                .offset(x: 4, y: 4)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Change your picture"))
                    .onChange(of: photoItem) { _, item in
                        Task { await loadPhoto(item) }
                    }

                    // As on the board (N2, DuoG): your name, and how long you've had your cat.
                    VStack(alignment: .leading, spacing: 2) {
                        let name = game.player?.ownerName ?? ""
                        Text(name.isEmpty ? String(localized: "You and \(game.catName)") : name).font(.headline).foregroundStyle(Theme.ink)
                        if let since = game.player?.createdAt {
                            Text("With \(game.catName) since \(since.formatted(.dateTime.day().month(.wide)))")
                                .font(.subheadline).foregroundStyle(Theme.ink2)
                        }
                        if game.player?.ownerPhoto != nil {
                            Button("Remove picture") { game.setOwnerPhoto(nil); photoItem = nil }
                                .font(.footnote).foregroundStyle(Theme.ink2)
                                .buttonStyle(.borderless)
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
            }
            // As on the board (N2): three small tiles under your name.
            Section {
                HStack(spacing: 8) {
                    let met = CatCatalogue.metCount(game.catsMet, region: game.region)
                    stat("\(friends.friends.count)", friends.friends.count == 1 ? String(localized: "friend") : String(localized: "friends"))
                    stat("\(game.builtBuildings.count)", game.builtBuildings.count == 1 ? String(localized: "building") : String(localized: "buildings"))
                    stat("\(met)", String(localized: "cats met"))
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
    }

    @ViewBuilder private var menuSection: some View {
            Section {
                NavigationLink { DiaryView() } label: { row(String(localized: "\(game.catName)'s diary"), String(localized: "Today")) }
                NavigationLink { GuestBookView() } label: {
                    row(String(localized: "Guest book"), friends.guestBook.count == 1 ? String(localized: "1 note") : String(localized: "\(friends.guestBook.count) notes"))
                }
                NavigationLink { HistoryView() } label: { row(String(localized: "History"), String(localized: "This week")) }
                NavigationLink { GoalSettingsView() } label: { row(String(localized: "Daily goal"), GameStore.amount(game.goal.target, game.goal.measure)) }
                NavigationLink { PrivacySettingsView() } label: { row(String(localized: "Privacy and sharing"), "") }
                NavigationLink { SettingsView() } label: { row(String(localized: "Settings"), "") }
                NavigationLink { HelpView() } label: { row(String(localized: "Help and support"), "") }
            }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
            Text(label).font(.caption).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private func row(_ title: String, _ value: String) -> some View {
        // Stacks the value under the title at large text sizes instead of cutting either off.
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).foregroundStyle(Theme.ink)
                Spacer()
                Text(value).foregroundStyle(Theme.ink2)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Theme.ink)
                if !value.isEmpty { Text(value).foregroundStyle(Theme.ink2) }
            }
        }
    }
}

struct HistoryView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Week().card()
                Text("A rest day won't break your streak.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
            .padding(16)
        }
        .background(Theme.cream)
        .boardTitle(Text("This week"), kicker: Text("History"))
    }

    /// This week's steps as bars, also shown beside the menu on the open Duo.
    struct Week: View {
        @Environment(GameStore.self) private var game

        var body: some View {
            let days = game.recentDays(7)
            let best = max(game.goal.target, days.map(\.steps).max() ?? 0)
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text("\(days.map(\.steps).reduce(0, +).formatted()) steps").font(.headline).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(AttributedString(localized: "Goal met on ^[\(days.filter(\.metGoal).count) day](inflect: true)")).font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(days.map(\.steps).reduce(0, +).formatted()) steps").font(.headline).foregroundStyle(Theme.ink)
                        Text(AttributedString(localized: "Goal met on ^[\(days.filter(\.metGoal).count) day](inflect: true)")).font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(days, id: \.day) { day in
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(day.metGoal ? Theme.walk : Color(hex: 0xF0C9A0))
                                .frame(height: max(4, 140 * CGFloat(day.steps) / CGFloat(max(1, best))))
                            Text(day.day.formatted(.dateTime.weekday(.abbreviated))).font(.caption2).foregroundStyle(Theme.ink2)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text("\(day.day.formatted(.dateTime.weekday(.wide))), \(day.steps.formatted()) steps"))
                    }
                }
                .frame(height: 170, alignment: .bottom)
                if days.isEmpty {
                    Text("Your week will fill in as you walk.").font(.footnote).foregroundStyle(Theme.ink2)
                }
            }
        }
    }
}

struct GoalSettingsView: View {
    @Environment(GameStore.self) private var game
    @State private var target = 7_000
    @State private var measure: GoalMeasure = .steps
    @State private var spread = false

    var body: some View {
        Form {
            Section {
                Stepper(value: $target, in: DailyGoal.range(for: measure), step: DailyGoal.step(for: measure)) {
                    VStack(alignment: .leading) {
                        Text(measure == .distance ? "Distance per day" : (measure == .wheelchairPushes ? "Pushes and steps per day" : "Steps per day"))
                            .font(.footnote).foregroundStyle(Theme.ink2)
                        Text(GameStore.amount(target, measure)).font(.title.weight(.bold)).foregroundStyle(Theme.ink)
                    }
                }
            }
            Section(String(localized: "Count")) {
                Picker(String(localized: "Count"), selection: $measure) {
                    Text("Steps").tag(GoalMeasure.steps)
                    Text("Distance").tag(GoalMeasure.distance)
                    Text("Wheelchair pushes").tag(GoalMeasure.wheelchairPushes)
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Section {
                Toggle(isOn: $spread) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Spread finds across my goal")
                        Text("Finds come at about 30%, 70% and 100% of your goal.").font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Daily goal"))
        .onAppear {
            target = game.goal.target
            measure = game.goal.measure
            spread = game.player?.spreadFinds ?? false
        }
        .onDisappear { game.updateGoal(DailyGoal(target: target, measure: measure), spreadFinds: spread) }
    }
}

struct PrivacySettingsView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let p = game.player
        Form {
            Section(String(localized: "Your room")) {
                toggle(String(localized: "Friends can visit"), String(localized: "Only friends you've added."),
                       p?.friendsCanVisit ?? true) { game.setPrivacy(friendsCanVisit: $0) }
                toggle(String(localized: "\(game.catName) can wander to friends"),
                       String(localized: "Goes while you're away and is always home when you open the app."),
                       p?.mochiCanWander ?? true) { game.setPrivacy(mochiCanWander: $0) }
                toggle(String(localized: "Quiet hours"), String(localized: "No visits from 10 pm to 8 am"),
                       p?.quietHours ?? true) { game.setPrivacy(quietHours: $0) }
            }
            Section {
                toggle(String(localized: "Your step count"),
                       String(localized: "Off by default. Friends see what \(game.catName) is doing, not your numbers."),
                       p?.showStepsToFriends ?? false) { game.setPrivacy(showSteps: $0) }
            } header: {
                Text("What friends see")
            } footer: {
                Text("Your step data stays on your phone and is never used for ads.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Privacy and sharing"))
    }

    private func toggle(_ title: String, _ detail: String, _ value: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { value }, set: set)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
    }
}

struct SettingsView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        Form {
            Section {
                NavigationLink { NotificationSettingsView() } label: {
                    LabeledContent(String(localized: "Notifications"), value: String(localized: "\(game.player?.notificationsPerDay ?? 3) a day"))
                }
            }
            Section {
                Toggle(isOn: Binding(get: { game.player?.walkActivityEnabled ?? true }, set: { game.setWalkActivity($0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Walk on the Lock Screen")
                        Text("Shows today's walk until you reach your goal.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
            }
            Section {
                NavigationLink { DeleteAccountView() } label: {
                    Text("Delete account and data").foregroundStyle(Theme.danger)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Settings"))
    }
}

struct NotificationSettingsView: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        Form {
            Section {
                toggle(.find, String(localized: "Finds"), String(localized: "When \(game.catName) brings something home."))
                toggle(.visit, String(localized: "Visits"), String(localized: "When a friend's cat drops by."))
                toggle(.eveningNudge, String(localized: "Evening nudge"),
                       String(localized: "One gentle reminder in the evening if you're close to your goal."))
            } header: {
                Text("What you hear about")
            }

            Section {
                Picker(String(localized: "At most per day"), selection: Binding(
                    get: { game.player?.notificationsPerDay ?? 3 },
                    set: { game.setNotificationsPerDay($0) })) {
                    ForEach(NoticeBudget.allowedCaps, id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel(Text("Notifications at most per day"))
            } header: {
                Text("At most per day")
            } footer: {
                Text("Nothing between 10 pm and 7 am.")
            }

            Section {
                Toggle(isOn: Binding(get: { game.player?.purrHaptics ?? true }, set: { game.setPurrHaptics($0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Purring and sounds")
                        Text("A soft buzz and a purr when you pet \(game.catName), and a munch for treats. Sounds play when the ringer is on.").font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
            }

            if #available(iOS 26.0, *) {
                Section {
                    NavigationLink { WakeAlarmView() } label: {
                        LabeledContent(String(localized: "Wake-up alarm"), value: alarmSummary)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Notifications"))
    }

    private var alarmSummary: String {
        guard let alarm = game.player?.wakeAlarm, alarm.isOn else { return String(localized: "Off") }
        return WakeAlarmView.timeText(alarm)
    }

    private func toggle(_ kind: NoticeKind, _ title: String, _ detail: String) -> some View {
        Toggle(isOn: Binding(get: { game.player?.wants(kind) ?? true }, set: { game.setNotice(kind, on: $0) })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
    }
}

/// An optional real alarm with the cat. Stop and Snooze only.
struct WakeAlarmView: View {
    @Environment(GameStore.self) private var game
    @State private var alarm = WakeAlarm()
    @State private var time = Date()
    @State private var message: String?
    @State private var isSaving = false
    @State private var loaded = false

    var body: some View {
        Form {
            Section {
                Toggle(String(localized: "Wake-up alarm"), isOn: $alarm.isOn)
            } footer: {
                Text("Rings even on silent. Stop and Snooze only.")
            }

            if alarm.isOn {
                Section {
                    DatePicker(String(localized: "Time"), selection: $time, displayedComponents: .hourAndMinute)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Days")
                        HStack(spacing: 6) {
                            ForEach(Self.dayOrder, id: \.self) { day in
                                dayButton(day)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            if let message {
                Section {
                    Text(message).foregroundStyle(Theme.danger)
                    Button("Try again") { Task { await save() } }
                }
            }

            Section {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving { ProgressView().tint(Theme.cream) } else { Text("Save") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isSaving)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .tint(Theme.ink)
        .boardTitle(Text("Wake-up alarm"))
        .onAppear {
            guard !loaded, let saved = game.player?.wakeAlarm else { return }
            loaded = true
            alarm = saved
            time = Calendar.current.date(bySettingHour: saved.hour, minute: saved.minute, second: 0, of: Date()) ?? Date()
        }
    }

    private func dayButton(_ day: Int) -> some View {
        let on = alarm.weekdays.contains(day)
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let full = Calendar.current.standaloneWeekdaySymbols
        return Button {
            if on { alarm.weekdays.remove(day) } else { alarm.weekdays.insert(day) }
        } label: {
            Text(symbols[day - 1])
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(on ? Theme.cream : Theme.ink)
                .background(on ? Theme.ink : Theme.card, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(full[day - 1]))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Weekdays in the order of the user's calendar.
    static var dayOrder: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    static func timeText(_ alarm: WakeAlarm) -> String {
        let date = Calendar.current.date(bySettingHour: alarm.hour, minute: alarm.minute, second: 0, of: Date()) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        var updated = alarm
        updated.hour = parts.hour ?? 7
        updated.minute = parts.minute ?? 0
        if updated.weekdays.isEmpty { updated.weekdays = Set(1...7) }
        message = await game.setWakeAlarm(updated)
        if message == nil { alarm = updated } else { alarm.isOn = false }
    }
}

struct DeleteAccountView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    @State private var confirmation = ""
    @State private var isDeleting = false
    @State private var failure: String?

    var body: some View {
        Form {
            Section {
                Text("This removes your room, your house in friends' towns and your visits from our servers. \(game.catName)'s collection and purchases on this phone go too. Your steps stay in Apple Health.")
                    .foregroundStyle(Theme.ink)
            }
            Section(String(localized: "Type delete to confirm")) {
                TextField(String(localized: "delete"), text: $confirmation)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Section {
                Button(role: .destructive) {
                    Task { await deleteAccount() }
                } label: {
                    Text("Delete my account").frame(maxWidth: .infinity)
                }
                .disabled(confirmation.lowercased() != String(localized: "delete") || isDeleting)
                if isDeleting {
                    HStack(spacing: 8) { ProgressView(); Text("Deleting from iCloud") }
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
                if let failure {
                    Text(failure).font(.footnote).foregroundStyle(Theme.ink)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Account"))
    }

    /// iCloud first, then this phone: if iCloud can't be reached, nothing is deleted and the button works again.
    private func deleteAccount() async {
        isDeleting = true
        failure = nil
        if let message = await friends.deleteAccount() {
            failure = message
            isDeleting = false
            return
        }
        game.deleteEverything()
        UserDefaults.standard.removeObject(forKey: "announcedEvents")
        isDeleting = false
    }
}

struct HelpView: View {
    var body: some View {
        List {
            Section(String(localized: "Common questions")) {
                DisclosureGroup(String(localized: "Why aren't my steps showing?")) {
                    Text("Open the Health app, tap your picture, then Apps, then Meowtown, and turn on Steps.")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
                DisclosureGroup(String(localized: "Can friends see my steps?")) {
                    Text("Only if you turn on \"Your step count\" in Privacy and sharing. It's off by default.")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
            }
            Section {
                LabeledContent(String(localized: "Version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Help and support"))
    }
}
