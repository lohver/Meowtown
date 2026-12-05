import SwiftUI
import MeowtownCore

// MARK: - Projects list (N3)

struct ProjectsView: View {
    @Environment(FriendsStore.self) private var friends
    @State private var starting = false

    var body: some View {
        let building = friends.projects.filter { !$0.isFinished }
        let built = friends.projects.filter(\.isFinished)
        List {
            Section {
                if building.isEmpty {
                    Text("Nothing being built yet. Start something with friends.").font(.subheadline).foregroundStyle(Theme.ink2)
                }
                ForEach(building) { project in
                    NavigationLink { ProjectDetailView(projectID: project.id) } label: { row(project) }
                }
            } header: { Text("Building now") }
            if !built.isEmpty {
                Section {
                    ForEach(built) { project in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(project.kind?.localizedName ?? project.building).font(.body.weight(.semibold))
                            Text("With \(friends.names(of: project))").font(.footnote).foregroundStyle(Theme.ink2)
                        }
                        .foregroundStyle(Theme.ink)
                        .accessibilityElement(children: .combine)
                    }
                } header: { Text("Built") }
            }
            Section {
                Button { starting = true } label: { Label("Start a project", systemImage: "plus") }
                    .disabled(friends.friends.isEmpty)
            } footer: {
                if friends.friends.isEmpty { Text("Add a friend first. Projects are built together.") }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.cream)
        .navigationTitle(Text("Projects"))
        .sheet(isPresented: $starting) { StartProjectView() }
    }

    private func row(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(project.kind?.localizedName ?? project.building).font(.body.weight(.semibold))
                Spacer()
                Text("\(project.percentDone)%").font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ProgressView(value: Double(project.percentDone), total: 100).tint(Theme.walk).accessibilityHidden(true)
            Text("With \(friends.names(of: project))").font(.footnote).foregroundStyle(Theme.ink2)
        }
        .foregroundStyle(Theme.ink)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Start a project (T2)

struct StartProjectView: View {
    @Environment(FriendsStore.self) private var friends
    @Dismiss private var dismiss
    @State private var kind: BuildingKind = .park
    @State private var chosen: Set<String> = []
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(BuildingKind.allCases, id: \.self) { option in
                            Button { kind = option } label: {
                                VStack(spacing: 4) {
                                    BuildingArt(kind: option).frame(width: 64)
                                    Text(option.localizedName).font(.subheadline.weight(.semibold))
                                    Text(option.needsLine).font(.caption).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
                                }
                                .foregroundStyle(Theme.ink)
                                .frame(maxWidth: .infinity, minHeight: 72)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(kind == option ? Theme.ink : .clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(kind == option ? .isSelected : [])
                        }
                    }
                    Text("Who's building it with you?").font(.headline).foregroundStyle(Theme.ink)
                    VStack(spacing: 0) {
                        ForEach(friends.friends) { friend in
                            Toggle(isOn: Binding(get: { chosen.contains(friend.id) },
                                                 set: { if $0 { chosen.insert(friend.id) } else { chosen.remove(friend.id) } })) {
                                HStack(spacing: 10) {
                                    CatAvatar(coat: friend.coat, size: 32)
                                    Text(friend.name).foregroundStyle(Theme.ink)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .card()
                    Text(kind.isLarge ? String(localized: "A big one: it needs at least 4 friends and takes a few weeks. It never expires.")
                                      : String(localized: "When it's finished, it appears in each builder's town."))
                        .font(.footnote).foregroundStyle(Theme.ink2)
                    if let message { Text(message).font(.subheadline).foregroundStyle(Theme.danger) }
                    Button(startLabel) {
                        Task {
                            message = await friends.startProject(kind, with: Array(chosen))
                            if message == nil { dismiss() }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!kind.friendsNeeded.contains(chosen.count))
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("Start a project"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private var startLabel: String {
        let n = chosen.count
        let name = kind.localizedName.lowercased()
        if n == 0 { return String(localized: "Start the \(name)") }
        return n == 1 ? String(localized: "Start the \(name) with 1 friend") : String(localized: "Start the \(name) with \(n) friends")
    }
}

// MARK: - A project (T3, M3) and chipping in (T4)

struct ProjectDetailView: View {
    @Environment(FriendsStore.self) private var friends
    let projectID: String
    @State private var chippingIn = false

    var body: some View {
        if let project = friends.projects.first(where: { $0.id == projectID }), let kind = project.kind {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(kind.localizedName).font(.pixel(26)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                    Text("With \(friends.names(of: project))").font(.subheadline).foregroundStyle(Theme.ink2)
                    VStack(spacing: 12) {
                        ForEach(project.needs.keys.sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { find in
                            let total = project.needs[find] ?? 0
                            let given = total - project.stillNeeded(find)
                            HStack(spacing: 12) {
                                FindIcon(kind: find).frame(width: 30, height: 30).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(find.localizedName).font(.subheadline.weight(.semibold))
                                        Spacer()
                                        Text("\(given) of \(total)").font(.subheadline).foregroundStyle(Theme.ink2)
                                    }
                                    ProgressView(value: Double(given), total: Double(max(1, total))).tint(Theme.walk)
                                }
                                .foregroundStyle(Theme.ink)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .card()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("When it opens").font(.headline)
                        Text(kind.localizedWhenItOpens).font(.subheadline).foregroundStyle(Theme.ink2)
                    }
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                    Text("Builders see who chipped in, never how much. Projects never fail or expire.")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                    if !project.isFinished {
                        Button("Chip in some finds") { chippingIn = true }.buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("Project"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $chippingIn) { ChipInView(project: project) }
        }
    }
}

struct ChipInView: View {
    @Environment(FriendsStore.self) private var friends
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    let project: Project
    @State private var amounts: [FindKind: Int] = [:]
    @State private var message: String?

    var body: some View {
        let shelf = game.shelf
        let kinds = project.needs.keys.sorted { $0.rawValue < $1.rawValue }.filter { project.stillNeeded($0) > 0 }
        let total = amounts.values.reduce(0, +)
        NavigationStack {
            Form {
                Section {
                    ForEach(kinds, id: \.self) { kind in
                        let limit = min(shelf.spares(of: kind), project.stillNeeded(kind))
                        Stepper(value: Binding(get: { amounts[kind] ?? 0 }, set: { amounts[kind] = $0 }), in: 0...max(0, limit)) {
                            HStack(spacing: 10) {
                                FindIcon(kind: kind).frame(width: 26, height: 26).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(kind.localizedName): \(amounts[kind] ?? 0)")
                                    Text("\(shelf.spares(of: kind)) spare").font(.footnote).foregroundStyle(Theme.ink2)
                                }
                            }
                        }
                        .disabled(limit == 0)
                    }
                } footer: {
                    Text("Only spares can go to a project. Your shelf keeps one of each.")
                }
                if let message { Section { Text(message) } }
                Section {
                    Button(total == 1 ? String(localized: "Give 1 find") : String(localized: "Give \(total) finds")) {
                        Task {
                            let given = await friends.chipIn(amounts.filter { $0.value > 0 }, to: project.id)
                            if given > 0 { dismiss() } else { message = String(localized: "Nothing spare to give yet.") }
                        }
                    }
                    .disabled(total == 0)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.cream)
            .navigationTitle(Text("Chip in for the \(project.kind?.localizedName.lowercased() ?? "project")"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

// MARK: - A building opens (T5)

struct ProjectOpenedView: View {
    @Environment(FriendsStore.self) private var friends
    let project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("The \(project.kind?.localizedName.lowercased() ?? "building") is open!").font(.pixel(24)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text("You and \(friends.names(of: project)) built it. It now stands in each of your towns.")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            if let kind = project.kind {
                Text(kind.localizedWhenItOpens).font(.subheadline).foregroundStyle(Theme.ink)
            }
            Button("Back to your town") { friends.justOpened = nil }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cream)
    }
}

extension BuildingKind {
    var localizedName: String {
        switch self {
        case .park: return String(localized: "Park")
        case .cafe: return String(localized: "Café")
        case .fountain: return String(localized: "Fountain")
        case .catTreePlaza: return String(localized: "Cat-tree plaza")
        case .hawkerCentre: return String(localized: "Hawker centre")
        }
    }

    var localizedWhenItOpens: String { String(localized: String.LocalizationValue(whenItOpens)) }

    var needsLine: String {
        ListFormatter.localizedString(byJoining: needs.keys.sorted { $0.rawValue < $1.rawValue }.map { $0.localizedName.lowercased() })
    }
}
