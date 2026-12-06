import SwiftUI
import CoreImage.CIFilterBuiltins
import MeowtownCore

// MARK: - Guest book (V9)

/// Every note friends have left. Reached by tapping the corkboard or from Me.
struct GuestBookView: View {
    @Environment(FriendsStore.self) private var friends

    var body: some View {
        List {
            Section {
                if friends.guestBook.isEmpty {
                    Text("Notes from friends will show up here.")
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
                ForEach(friends.guestBook) { mail in
                    GuestBookRow(mail: mail, friend: friends.friend(mail.fromFriendID))
                        .swipeActions {
                            Button(role: .destructive) { friends.deleteNote(mail.id) } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            } footer: {
                Text("Swipe left to delete a note.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .boardTitle(Text("Guest book"))
        .onAppear { friends.markAllRead() }
    }
}

struct GuestBookRow: View {
    let mail: Mail
    let friend: Friend?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CatAvatar(coat: friend?.coat ?? .white)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(friend.map { "\($0.name) and \($0.catName)" } ?? String(localized: "A friend"))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(mail.created.formatted(.relative(presentation: .named))).font(.caption).foregroundStyle(Theme.ink2)
                }
                if let note = mail.note {
                    Text("\"\(note)\"")
                        .font(.pixel(15, relativeTo: .body))
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
                }
                if let find = mail.find {
                    Label("Left \(find.withArticle)", systemImage: "gift").font(.caption).foregroundStyle(Theme.ink2)
                }
            }
            .foregroundStyle(Theme.ink)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct CatAvatar: View {
    let coat: Coat
    var size: CGFloat = 44

    var body: some View {
        PixelSprite(grid: SpriteGrids.head, coat: coat, scale: size / 11)
            .frame(width: size, height: size)
            .background(Color(hex: 0xFDEBD3), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

// MARK: - Activity (N1)

struct ActivityView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @State private var selected: String?
    @State private var visiting: String?

    var body: some View {
        Group {
            if fold.isOpen {
                // Open Duo, as on the board (DuoL): what happened on the left, the selected moment on the right.
                FoldColumns {
                    list
                } trailing: {
                    Group {
                        if let mail = friends.inbox.first(where: { $0.id == (selected ?? friends.inbox.first?.id) }) {
                            detail(mail)
                        } else {
                            Text("Pick a moment to see it here.").font(.subheadline).foregroundStyle(Theme.ink2)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            } else {
                list
            }
        }
        .background(Theme.cream)
        .boardTitle(Text("Activity"))
        .navigationDestination(item: $visiting) { VisitView(friendID: $0) }
        .onAppear { friends.markAllRead() }
    }

    private func detail(_ mail: Mail) -> some View {
        let friend = friends.friend(mail.fromFriendID)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(line(mail)).font(.pixel(22)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                RoomScene(room: .livingRoom, evening: game.isEvening, shelf: game.shelfKinds,
                          coat: game.player?.coat ?? .calico, pose: .sitting,
                          furniture: game.placedFurniture, wall: game.player?.wall ?? .cream,
                          guests: mail.kind == .visit || mail.kind == .wanderedIn ? [friend?.coat ?? .white] : [],
                          accessibilityText: Text(line(mail)), cornerRadius: 20)
                GuestBookRow(mail: mail, friend: friend).card()
                if let friend {
                    Button("Visit \(friend.name)") { visiting = friend.id }
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
            .padding(16)
        }
    }

    /// Grouped by day, newest first, as on the board (N1, DuoL): Today, Yesterday, then dates.
    private var days: [(title: String, mail: [Mail])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: friends.inbox) { calendar.startOfDay(for: $0.created) }
        return groups.keys.sorted(by: >).map { day in
            let title: String
            if calendar.isDateInToday(day) { title = String(localized: "Today") }
            else if calendar.isDateInYesterday(day) { title = String(localized: "Yesterday") }
            else { title = day.formatted(.dateTime.weekday(.wide).day().month(.wide)) }
            return (title, (groups[day] ?? []).sorted { $0.created > $1.created })
        }
    }

    private var list: some View {
        List {
            if friends.inbox.isEmpty {
                Text("Visits, gifts and notes from friends show up here.")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ForEach(days, id: \.title) { day in
                Section {
                    ForEach(day.mail) { mail in
                        if fold.isOpen {
                            Button { selected = mail.id } label: { row(mail) }
                                .listRowBackground((selected ?? friends.inbox.first?.id) == mail.id ? Theme.card : Color.white)
                                .accessibilityAddTraits((selected ?? friends.inbox.first?.id) == mail.id ? .isSelected : [])
                        } else {
                            row(mail)
                        }
                    }
                } header: {
                    Text(day.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink).textCase(nil)
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    /// As on the board (N1): the friend's cat, the line with their name in bold, and the time on the right.
    private func row(_ mail: Mail) -> some View {
        HStack(spacing: 12) {
            if let friend = friends.friend(mail.fromFriendID) {
                CatAvatar(coat: friend.coat)
            } else {
                Image(systemName: icon(mail.kind))
                    .font(.system(size: 16, weight: .medium)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.peach, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
            }
            Text(friends.activityText(mail)).font(.subheadline).foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(mail.created.formatted(date: .omitted, time: .shortened).lowercased())
                .font(.caption).foregroundStyle(Theme.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    private func icon(_ kind: Mail.Kind) -> String {
        switch kind {
        case .visit, .wanderedIn: return "person.2"
        case .gift: return "gift"
        case .note: return "note.text"
        case .groupPhoto: return "camera"
        case .projectInvite, .chipIn: return "building.columns"
        case .helpExplore: return "map"
        }
    }

    private func line(_ mail: Mail) -> String { friends.activityLine(mail) }
}

extension FriendsStore {
    /// One line about something a friend did, as Activity and the Friends news card show it.
    /// With `bold`, the friend's or cat's name is marked for bold, as on the board (N1, V1).
    func activityLine(_ mail: Mail, bold: Bool = false) -> String {
        func b(_ s: String) -> String {
            guard bold else { return s }
            let escaped = s.replacingOccurrences(of: "*", with: "\\*").replacingOccurrences(of: "_", with: "\\_")
            return "**" + escaped + "**"
        }
        let name = b(friend(mail.fromFriendID)?.name ?? String(localized: "A friend"))
        let cat = b(friend(mail.fromFriendID)?.catName ?? String(localized: "their cat"))
        switch mail.kind {
        case .gift: return String(localized: "\(name) left \(mail.treat.map { $0.withArticle } ?? mail.find?.withArticle ?? "a gift") at your door")
        case .note: return String(localized: "\(name) left a note on your corkboard")
        case .visit: return String(localized: "\(name) and \(cat) dropped by")
        case .groupPhoto: return String(localized: "\(name) took a group photo with your cat")
        case .wanderedIn: return String(localized: "\(cat) wandered over for a nap")
        case .projectInvite: return String(localized: "\(name) started the \(mail.project?.kind?.name.lowercased() ?? "project") with you")
        case .chipIn: return String(localized: "\(name) chipped in to a project")
        case .helpExplore: return String(localized: "\(cat) cleared some clouds in your town")
        }
    }

    /// The line as styled text, with the name in bold.
    func activityText(_ mail: Mail) -> AttributedString {
        let md = activityLine(mail, bold: true)
        return (try? AttributedString(markdown: md)) ?? AttributedString(activityLine(mail))
    }
}

// MARK: - Friends list (V1)

struct FriendsListView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @State private var adding = false
    @State private var selected: String?
    @State private var visiting: String?
    @State private var profile: String?

    var body: some View {
        if fold.isOpen {
            // Open Duo: friends on one side, the selected friend on the other.
            FoldColumns(alignment: .center) {
                list
            } trailing: {
                Group {
                    if let id = selected ?? friends.friends.first?.id {
                        FriendProfileView(friendID: id).id(id)
                    } else {
                        Text("Pick a friend to see their cat.").font(.subheadline).foregroundStyle(Theme.ink2)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .background(Theme.cream)
            .boardTitle(Text("Friends"), kicker: Text("^[\(friends.friends.count) friend](inflect: true)"))
            .sheet(isPresented: $adding) { AddFriendView() }
        } else {
            list
                .boardTitle(Text("Friends"), kicker: Text("^[\(friends.friends.count) friend](inflect: true)"))
                .sheet(isPresented: $adding) { AddFriendView() }
        }
    }

    private var list: some View {
        List {
            if let error = friends.errorMessage {
                Section {
                    Text(error).font(.subheadline).foregroundStyle(Theme.ink)
                    Button("Try again") { Task { await friends.refresh() } }
                }
            }
            newsSection
            friendsSection
        }
        .scrollContentBackground(.hidden)
        // Under the list rather than in it, so the button's outline isn't clipped by the list's rounded rows.
        .safeAreaInset(edge: .bottom) {
            Button { adding = true } label: { Label("Add a friend", systemImage: "person.badge.plus") }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.horizontal, 20).padding(.vertical, 10)
                .background(Theme.cream)
        }
        .background(Theme.cream)
        .refreshable { await friends.refresh() }
        .navigationDestination(item: $visiting) { VisitView(friendID: $0) }
        .navigationDestination(item: $profile) { FriendProfileView(friendID: $0) }
    }

    @ViewBuilder private var newsSection: some View {
        if let news = latestNews {
            // As on the board (V1): the latest thing a friend's cat did while you were out.
            Section {
                HStack(spacing: 12) {
                    CatAvatar(coat: friends.friend(news.fromFriendID)?.coat ?? .white)
                    Text(friends.activityText(news)).font(.subheadline).foregroundStyle(Theme.ink)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var friendsSection: some View {
        Section {
            if friends.friends.isEmpty {
                Text("No friends yet. Add someone with a link or a QR code.")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ForEach(friends.friends) { friend in friendRow(friend) }
        }
    }

    @ViewBuilder private func friendRow(_ friend: Friend) -> some View {
        let isSelected = (selected ?? friends.friends.first?.id) == friend.id
        if fold.isOpen {
            Button { selected = friend.id } label: { row(friend) }
                .listRowBackground(isSelected ? Theme.card : Color.white)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            // A plain row, as on the board (V1): no arrow on the right.
            Button { profile = friend.id } label: { row(friend).contentShape(Rectangle()) }
                .buttonStyle(.plain)
        }
    }

    /// Today's newest visit or gift, for the card at the top.
    private var latestNews: Mail? {
        friends.inbox
            .filter { Calendar.current.isDateInToday($0.created) && [.visit, .wanderedIn, .gift].contains($0.kind) }
            .max { $0.created < $1.created }
    }

    private func row(_ friend: Friend) -> some View {
        HStack(spacing: 12) {
            CatAvatar(coat: friend.coat)
            VStack(alignment: .leading, spacing: 2) {
                Text(friend.name).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(friend.statusLine(friendName: { friends.friend($0)?.catName }))
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 8)
            // As on the board (V1): Visit a cat at home, Join a cat party.
            if friend.status.activity == .atHome {
                Button { visiting = friend.id } label: {
                    Text(friend.status.isParty ? String(localized: "Join") : String(localized: "Visit"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.cream)
                        .padding(.horizontal, 16)
                        .frame(minHeight: Theme.touch)
                        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(friend.status.isParty ? Text("Join \(friend.catName)'s party") : Text("Visit \(friend.name)"))
            }
        }
    }
}

extension Friend {
    func statusLine(friendName: (String) -> String?) -> String {
        switch status.activity {
        case .atHome where status.isParty: return String(localized: "\(catName) has \(status.guests) guests. Cat party!")
        case .atHome: return String(localized: "\(catName) is at home")
        case .asleep: return String(localized: "\(catName) is asleep")
        case .visiting:
            if status.visitingFriendID == FriendsStore.meID { return String(localized: "\(catName) is visiting you") }
            if let id = status.visitingFriendID, let other = friendName(id) {
                return String(localized: "\(catName) is out visiting \(other)")
            }
            return String(localized: "\(catName) is out visiting")
        case .exploring: return String(localized: "\(catName) is out exploring")
        }
    }
}

// MARK: - Add a friend (E1)

struct AddFriendView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    @State private var link: URL?
    @State private var error: String?
    @State private var name = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Send this link, or let them scan the code. Friends see your cat, never your steps.")
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                    if game.player?.ownerName.isEmpty ?? true {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What should friends call you?").font(.headline).foregroundStyle(Theme.ink)
                            TextField(String(localized: "Your first name"), text: $name)
                                .textContentType(.givenName)
                                .padding(12)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                            Button("Continue") { game.setOwnerName(name) }
                                .buttonStyle(PrimaryButtonStyle())
                                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    } else if let link {
                        let card = InviteCard(link: link, ownerName: game.player?.ownerName ?? "", catName: game.catName,
                                              coat: game.player?.coat ?? .calico)
                        card.frame(maxWidth: .infinity)
                        ShareLink(item: link) { Label("Share invite link", systemImage: "square.and.arrow.up") }
                            .buttonStyle(PrimaryButtonStyle())
                        // The card itself as a picture, for a chat or a story.
                        if let picture = card.picture() {
                            ShareLink(item: picture, preview: SharePreview(Text("\(game.catName) wants to be friends"), image: picture)) {
                                Label("Share the card", systemImage: "photo")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    } else if let error {
                        Text(error).font(.subheadline).foregroundStyle(Theme.ink)
                        Button("Try again") { Task { await load() } }.buttonStyle(SecondaryButtonStyle())
                    } else {
                        ProgressView().frame(maxWidth: .infinity)
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(Text("Add a friend"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { await load() }
        }
    }

    private func load() async {
        error = nil
        do { link = try await friends.service.inviteLink() } catch {
            self.error = FriendsStore.message(for: error)
        }
    }
}

enum QRCode {
    /// A QR code in the app's warm brown on white. High error correction, so a picture can sit in the middle and
    /// it still scans (up to about 30% of the code can be covered).
    static func image(for text: String, dark: UInt32 = 0x3B2A2A) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "H"
        guard let code = filter.outputImage else { return nil }
        let colours = CIFilter.falseColor()
        colours.inputImage = code
        colours.color0 = CIColor(red: CGFloat((dark >> 16) & 0xFF) / 255, green: CGFloat((dark >> 8) & 0xFF) / 255,
                                 blue: CGFloat(dark & 0xFF) / 255)
        colours.color1 = CIColor(red: 1, green: 1, blue: 1)
        guard let output = colours.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)) else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}

/// The invite as a little card (Alvin: make it cute): your name and your cat's, and the QR code with your cat's face
/// in the middle. It still scans, thanks to the code's high error correction.
struct InviteCard: View {
    let link: URL
    let ownerName: String
    let catName: String
    let coat: Coat

    var body: some View {
        VStack(spacing: 12) {
            Text("\(ownerName) and \(catName)").font(.pixel(22)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            if let qr = QRCode.image(for: link.absoluteString) {
                ZStack {
                    Image(qr, scale: 1, label: Text("QR code for your invite link")).interpolation(.none).resizable()
                        .frame(width: 220, height: 220)
                    // Your cat's face in the middle, on a white tile.
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 4)
                        .padding(6)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                        .frame(width: 58, height: 58)
                        .accessibilityHidden(true)
                }
                .padding(14)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 18))
            }
            Text("Scan to be friends in Meowtown").font(.footnote).foregroundStyle(Theme.ink2)
        }
        .padding(18)
        .background(Theme.peach, in: RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Invite card for \(ownerName) and \(catName), with a QR code for your invite link"))
    }

    /// The card drawn as a picture to share.
    @MainActor
    func picture() -> Image? {
        let renderer = ImageRenderer(content: self.padding(12).background(Theme.cream))
        renderer.scale = 3
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}

// MARK: - Friend profile (Q12), options (E6) and block (Q9)

struct FriendProfileView: View {
    @Environment(FriendsStore.self) private var friends
    @Dismiss private var dismiss
    let friendID: String
    @Environment(\.fold) private var fold
    @State private var showingOptions = false
    @State private var confirmBlock = false
    @State private var visiting = false
    @State private var leavingGift = false

    var body: some View {
        if let friend = friends.friend(friendID) {
            ScrollView {
                // As on the board (Q12, DuoF): who, since when, their cat at home, what you've built, then the actions.
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(friend.name) and \(friend.catName)").font(.pixel(24)).foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        if let since = friends.friendSince[friendID] {
                            Text("Friends since \(since.formatted(.dateTime.month(.wide)))").font(.subheadline).foregroundStyle(Theme.ink2)
                        }
                    }
                    RoomScene(room: .livingRoom, evening: false, shelf: [], coat: friend.coat, pose: .sitting,
                              wall: friend.wall ?? .cream,
                              accessibilityText: Text(friend.statusLine(friendName: { friends.friend($0)?.catName })),
                              cornerRadius: 20)
                    VStack(spacing: 0) {
                        let built = friends.builtTogether(with: friendID)
                        if !built.isEmpty {
                            row(String(localized: "Built together"), ListFormatter.localizedString(byJoining: built.map { project in
                                let name = project.kind?.localizedName ?? project.building
                                return project.isFinished ? name : String(localized: "\(name) (\(project.percentDone)%)")
                            }))
                        }
                        row(String(localized: "Right now"), friend.statusLine(friendName: { friends.friend($0)?.catName }))
                        row(String(localized: "\(friend.catName) is"), friend.personality.short)
                    }
                    .card()
                    HStack(spacing: 10) {
                        Button("Visit") { visiting = true }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityLabel(Text("Visit \(friend.catName)"))
                        Button("Leave a gift") { leavingGift = true }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    NavigationLink { FriendTownView(friendID: friendID) } label: {
                        Label("See \(friend.name)'s town", systemImage: "map").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(fold.isOpen ? Text("Friends") : Text(friend.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingOptions = true } label: { Image(systemName: "ellipsis") }
                        .accessibilityLabel(Text("Options for \(friend.name)"))
                }
            }
            .confirmationDialog(Text(friend.name), isPresented: $showingOptions) {
                Button("Remove friend") { Task { await friends.remove(friendID); dismiss() } }
                Button("Block", role: .destructive) { confirmBlock = true }
            } message: {
                Text("\(friend.name) won't be told.")
            }
            .alert(Text("Block \(friend.name)?"), isPresented: $confirmBlock) {
                Button("Block", role: .destructive) { Task { await friends.block(friendID); dismiss() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Their house and notes will go. They won't be told.")
            }
            .navigationDestination(isPresented: $visiting) { VisitView(friendID: friendID) }
            .sheet(isPresented: $leavingGift) { LeaveGiftView(friend: friend) }
        } else {
            Text("This friend is no longer here.").foregroundStyle(Theme.ink2)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Theme.ink2)
            Spacer(minLength: 12)
            Text(value).foregroundStyle(Theme.ink).fontWeight(.semibold).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

extension Personality {
    /// A few words for the friend's page.
    var short: String {
        switch self {
        case .shy: return String(localized: "Shy at first, likes a slow blink")
        case .playful: return String(localized: "Always up for a game")
        case .sleepy: return String(localized: "Sleepy, loves a gentle head rub")
        case .curious: return String(localized: "Curious, treats work")
        }
    }

    func describe(catName: String) -> String {
        switch self {
        case .shy: return String(localized: "Shy. \(catName) likes a slow blink before a head rub.")
        case .playful: return String(localized: "Playful. \(catName) is always up for a game.")
        case .sleepy: return String(localized: "Sleepy. \(catName) loves a gentle head rub.")
        case .curious: return String(localized: "Curious. \(catName) wants to know what's in your pocket. Treats work.")
        }
    }
}

// MARK: - Visiting (V2, I3) and leaving a gift (V3)

struct VisitView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    let friendID: String
    @State private var message: String?
    @State private var warmedUp = false
    @State private var leavingGift = false

    var body: some View {
        if let friend = friends.friend(friendID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    let isHome = friend.status.activity == .atHome || friend.status.activity == .asleep
                    RoomScene(room: friend.status.room, evening: game.isEvening, shelf: [], coat: friend.coat, pose: .sitting,
                              wall: friend.wall ?? .cream, guests: [game.player?.coat ?? .calico], showsCat: isHome,
                              accessibilityText: Text(isHome ? "\(friend.catName) and \(game.catName) in \(friend.name)'s room"
                                                      : "\(game.catName) in \(friend.name)'s room. \(friend.catName) is out."))
                    if isHome {
                        SpeechBubble(text: message ?? String(localized: "\(game.catName) came along. \(friend.catName) is watching you both."))
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            action(.slowBlink, String(localized: "Slow blink"), "eye", friend)
                            action(.headRub, String(localized: "Head rub"), "hand.raised", friend)
                            action(.playTogether, String(localized: "Play"), "wand.and.stars", friend)
                            action(.treat, String(localized: "Treat"), "fish", friend)
                        }
                    } else {
                        SpeechBubble(text: String(localized: "\(friend.statusLine(friendName: { friends.friend($0)?.catName })). \(game.catName) can still nap here and leave a gift."))
                    }
                    Button("Leave a gift or a note") { leavingGift = true }
                        .buttonStyle(PrimaryButtonStyle())
                    if isHome {
                        Button("Group photo") { Task { await takeGroupPhoto(friend) } }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(Text("\(friend.name)'s room"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $leavingGift) { LeaveGiftView(friend: friend) }
        }
    }

    private func action(_ kind: VisitAction, _ title: String, _ icon: String, _ friend: Friend) -> some View {
        Button {
            Haptics.tap()
            if kind == friend.personality.likesFirst { warmedUp = true }
            message = reaction(kind, friend)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption)
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: Theme.touch + 16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    /// A keepsake of both cats together, saved to Photos. Your friend hears that you took one.
    private func takeGroupPhoto(_ friend: Friend) async {
        let card = GroupPhotoCard(friend: friend, catName: game.catName, coat: game.player?.coat ?? .calico, evening: game.isEvening)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        guard let image = renderer.uiImage else {
            message = String(localized: "The photo didn't come out. Please try again.")
            return
        }
        message = await PhotoSaver.save(image)
        await friends.sendGroupPhoto(to: friend.id)
        Haptics.tap()
    }

    private func reaction(_ kind: VisitAction, _ friend: Friend) -> String {
        let cat = friend.catName
        if kind == friend.personality.likesFirst {
            return String(localized: "\(cat) loves that. \(friend.name) will see you were here.")
        }
        if !warmedUp && friend.personality == .shy {
            return String(localized: "\(cat) isn't sure yet. Try a slow blink first.")
        }
        switch kind {
        case .slowBlink: return String(localized: "\(cat) blinks back slowly.")
        case .headRub: return String(localized: "\(cat) leans into the head rub.")
        case .playTogether: return String(localized: "\(cat) and \(game.catName) chase each other round the rug.")
        case .treat: return String(localized: "\(cat) crunches the treat happily.")
        }
    }
}

struct LeaveGiftView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    let friend: Friend
    @State private var gift: FindKind?
    @State private var treat: Treat?
    @State private var note = ""
    @State private var error: String?
    @State private var isSending = false

    var body: some View {
        let shelf = game.shelf
        let choices = FindKind.allCases.filter { shelf.count(of: $0) > 0 }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Pick a find, add a short note, or both.").font(.subheadline).foregroundStyle(Theme.ink2)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(choices, id: \.self) { kind in
                            let spare = shelf.available(of: kind)
                            Button { gift = gift == kind ? nil : kind; treat = nil } label: {
                                VStack(spacing: 4) {
                                    FindIcon(kind: kind).frame(width: 28, height: 28)
                                    Text(kind.localizedName).font(.caption.weight(.semibold))
                                    Text("\(spare) on your shelf").font(.caption2).foregroundStyle(Theme.ink2)
                                }
                                .foregroundStyle(Theme.ink)
                                .frame(maxWidth: .infinity, minHeight: 84)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(gift == kind ? Theme.ink : .clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                            .disabled(spare == 0)
                            .accessibilityValue(Text(gift == kind ? "Chosen" : ""))
                        }
                    }
                    let jar = game.treats
                    let treats = Treat.allCases.filter { jar.count(of: $0) > 0 }
                    if !treats.isEmpty {
                        Text("Or a treat from your kitchen").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink2)
                        ForEach(treats, id: \.self) { item in
                            Button { treat = treat == item ? nil : item; gift = nil } label: {
                                HStack {
                                    Text(item.localizedName).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text("\(jar.count(of: item)) in the jar").font(.footnote).foregroundStyle(Theme.ink2)
                                }
                                .foregroundStyle(Theme.ink)
                                .padding(12).frame(minHeight: Theme.touch)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(treat == item ? Theme.ink : .clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                            .accessibilityValue(Text(treat == item ? "Chosen" : ""))
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Add a note").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink2)
                        TextField(String(localized: "Say hello"), text: $note, axis: .vertical)
                            .lineLimit(1...3)
                            .padding(12)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                            .onChange(of: note) { _, new in if new.count > Mail.maxNoteLength { note = String(new.prefix(Mail.maxNoteLength)) } }
                        Text("Pinned to \(friend.catName)'s corkboard.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    if let error { Text(error).font(.subheadline).foregroundStyle(Theme.danger) }
                    Button {
                        Task { await send() }
                    } label: {
                        if isSending { ProgressView().tint(Theme.cream) } else {
                            Text(treat.map { String(localized: "Leave \($0.withArticle)") }
                                 ?? gift.map { String(localized: "Leave \($0.withArticle)") } ?? String(localized: "Just the note"))
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isSending)
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(Text("Leave a gift for \(friend.catName)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func send() async {
        isSending = true
        defer { isSending = false }
        error = await friends.leave(find: gift, treat: treat, note: note, for: friend.id)
        if error == nil { dismiss() }
    }
}

// MARK: - A visitor at home (E4)

struct VisitorCard: View {
    @Environment(GameStore.self) private var game
    let visitor: Friend
    @State private var said = false

    var body: some View {
        HStack(spacing: 12) {
            CatAvatar(coat: visitor.coat)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(visitor.catName) is visiting").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(said ? String(localized: "\(visitor.catName) blinks at you slowly.") : String(localized: "From \(visitor.name)'s house"))
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 8)
            Button {
                said = true
                Haptics.tap()
            } label: {
                Text("Say hello").font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .frame(minWidth: Theme.touch, minHeight: Theme.touch)
                    .contentShape(Rectangle())
            }
            .disabled(said)
        }
        .card()
    }
}

// MARK: - Welcome home (H1)

/// Your cat came home from a friend's while you were away, with a souvenir.
struct WelcomeHomeCard: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    let friend: Friend
    let souvenir: FindKind

    var body: some View {
        let sex = game.player?.sex ?? .ratherNotSay
        let subject = sex.subject.prefix(1).uppercased() + sex.subject.dropFirst()
        VStack(alignment: .leading, spacing: 10) {
            Text("\(game.catName)'s home! \(subject) spent some time at \(friend.name)'s.")
                .font(.pixel(17, relativeTo: .headline)).foregroundStyle(Theme.ink)
            Text("\(subject) napped with \(friend.catName) and brought you \(souvenir.withArticle).")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            Button("Put it on the shelf") { friends.welcomeHome = nil }
                .buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// The group photo: both cats in your friend's room, with a little caption, like a polaroid.
struct GroupPhotoCard: View {
    let friend: Friend
    let catName: String
    let coat: Coat
    let evening: Bool

    var body: some View {
        VStack(spacing: 10) {
            RoomScene(room: friend.status.room, evening: evening, shelf: [], coat: friend.coat, pose: .sitting,
                      wall: friend.wall ?? .cream, guests: [coat],
                      accessibilityText: Text("\(catName) and \(friend.catName)"))
                .frame(width: 320, height: 240)
            Text("\(catName) and \(friend.catName), \(Date().formatted(date: .long, time: .omitted))")
                .font(.pixel(14, relativeTo: .caption))
                .foregroundStyle(Theme.ink)
        }
        .padding(14)
        .background(Color.white)
    }
}
