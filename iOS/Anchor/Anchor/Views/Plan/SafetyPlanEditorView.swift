//
//  SafetyPlanEditorView.swift
//  Anchor
//
//  The safety plan as a list of sections you own. Each section is a card with
//  a title, your own words, an icon and a colour. Tap a card to change it, use
//  the plus to add one, hide one you do not want to see (it keeps its words),
//  reorder with the labelled button, and delete from inside a section or by
//  swiping. There is no Edit button and no separate form.
//
//  The pieces below the plan screen (`CustomSectionRecord`, `CustomSectionStyle`
//  and `CustomSectionEditor`) do not know anything about the safety plan, so
//  the Boundaries list and Person pages can use the same editor with their
//  own model.
//

import SwiftUI
import SwiftData

// MARK: - Reusable sections

/// What the shared section editor needs from a model. Any class that keeps a
/// title, some text, an icon, a colour name and a hidden flag can use it.
protocol CustomSectionRecord: AnyObject, Observable {
    var title: String { get set }
    var text: String { get set }
    var iconName: String { get set }
    var tintName: String { get set }
    var isHidden: Bool { get set }
    var lastEditedAt: Date { get set }
}

extension SafetyPlanSection: CustomSectionRecord {}

/// The colours a section can have, stored by name.
enum SectionTint: String, CaseIterable, Identifiable {
    case accent, sage, sky, amber, lilac, rose, stone

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .accent: return Anchor.Theme.accent
        case .sage: return Anchor.Theme.sage
        case .sky: return Color(red: 0.30, green: 0.60, blue: 0.88)
        case .amber: return Color(red: 0.93, green: 0.66, blue: 0.20)
        case .lilac: return Color(red: 0.62, green: 0.48, blue: 0.85)
        case .rose: return Color(red: 0.86, green: 0.40, blue: 0.48)
        case .stone: return Color.gray
        }
    }

    static func named(_ name: String) -> SectionTint {
        SectionTint(rawValue: name) ?? .sage
    }
}

enum CustomSectionStyle {
    struct Icon: Identifiable {
        let symbol: String
        let name: String
        var id: String { symbol }
    }

    static let icons: [Icon] = [
        Icon(symbol: "doc.text.fill", name: "Page"),
        Icon(symbol: "exclamationmark.triangle.fill", name: "Warning"),
        Icon(symbol: "leaf.fill", name: "Leaf"),
        Icon(symbol: "heart.fill", name: "Heart"),
        Icon(symbol: "house.fill", name: "Home"),
        Icon(symbol: "star.fill", name: "Star"),
        Icon(symbol: "person.2.fill", name: "People"),
        Icon(symbol: "phone.fill", name: "Phone"),
        Icon(symbol: "lightbulb.fill", name: "Idea"),
        Icon(symbol: "moon.fill", name: "Moon"),
        Icon(symbol: "sun.max.fill", name: "Sun"),
        Icon(symbol: "hand.raised.fill", name: "Hand"),
        Icon(symbol: "book.fill", name: "Book"),
        Icon(symbol: "music.note", name: "Music"),
        Icon(symbol: "figure.walk", name: "Walk"),
        Icon(symbol: "cup.and.saucer.fill", name: "Cup"),
        Icon(symbol: "shield.fill", name: "Shield"),
        Icon(symbol: "cross.case.fill", name: "First aid"),
        Icon(symbol: "bandage.fill", name: "Care"),
        Icon(symbol: "bubble.left.fill", name: "Talk"),
        Icon(symbol: "message.fill", name: "Message"),
        Icon(symbol: "envelope.fill", name: "Letter"),
        Icon(symbol: "bell.fill", name: "Bell"),
        Icon(symbol: "clock.fill", name: "Time"),
        Icon(symbol: "calendar", name: "Calendar"),
        Icon(symbol: "map.fill", name: "Map"),
        Icon(symbol: "location.fill", name: "Place"),
        Icon(symbol: "car.fill", name: "Car"),
        Icon(symbol: "bed.double.fill", name: "Bed"),
        Icon(symbol: "bolt.fill", name: "Energy"),
        Icon(symbol: "flame.fill", name: "Flame"),
        Icon(symbol: "drop.fill", name: "Water"),
        Icon(symbol: "wind", name: "Breath"),
        Icon(symbol: "cloud.fill", name: "Cloud"),
        Icon(symbol: "tree.fill", name: "Tree"),
        Icon(symbol: "pawprint.fill", name: "Pet"),
        Icon(symbol: "fork.knife", name: "Food"),
        Icon(symbol: "pills.fill", name: "Medicine"),
        Icon(symbol: "stethoscope", name: "Doctor"),
        Icon(symbol: "brain.head.profile", name: "Mind"),
        Icon(symbol: "figure.mind.and.body", name: "Calm"),
        Icon(symbol: "hands.sparkles.fill", name: "Care hands"),
        Icon(symbol: "lock.fill", name: "Lock"),
        Icon(symbol: "key.fill", name: "Key"),
        Icon(symbol: "flag.fill", name: "Flag"),
        Icon(symbol: "target", name: "Goal"),
        Icon(symbol: "list.bullet", name: "List"),
        Icon(symbol: "checkmark.circle.fill", name: "Done"),
        Icon(symbol: "pencil", name: "Write"),
        Icon(symbol: "camera.fill", name: "Photo"),
        Icon(symbol: "headphones", name: "Listen"),
        Icon(symbol: "paintbrush.fill", name: "Create"),
        Icon(symbol: "gamecontroller.fill", name: "Play"),
        Icon(symbol: "globe", name: "World")
    ]
}

/// One section in one sheet: its name, its words, how it looks, and whether it
/// shows. Delete sits under the form and asks first. Anything specific to a
/// screen goes in `extra`, as more rows in the form.
struct CustomSectionEditor<S: CustomSectionRecord, Extra: View>: View {
    let section: S
    var deleteQuestion: String = "Delete this section? What is written in it goes too."
    var onDelete: () -> Void
    @ViewBuilder var extra: () -> Extra

    private func edited<V>(_ get: @escaping () -> V, _ set: @escaping (V) -> Void) -> Binding<V> {
        Binding(get: get, set: { newValue in
            set(newValue)
            section.lastEditedAt = .now
        })
    }

    var body: some View {
        Anchor.ItemEditorSheet(
            title: section.title.isEmpty ? "New section" : section.title,
            onDelete: onDelete,
            deleteTitle: "Delete section",
            deleteQuestion: deleteQuestion
        ) {
            Form {
                Section("Name") {
                    TextField("Name this section", text: edited({ section.title }, { section.title = $0 }))
                }
                Section {
                    TextEditor(text: edited({ section.text }, { section.text = $0 }))
                        .frame(minHeight: 200)
                }
                Section("Look") {
                    Picker("Icon", selection: edited({ section.iconName }, { section.iconName = $0 })) {
                        ForEach(CustomSectionStyle.icons) { icon in
                            Label(icon.name, systemImage: icon.symbol).tag(icon.symbol)
                        }
                    }
                    Picker("Colour", selection: edited({ section.tintName }, { section.tintName = $0 })) {
                        ForEach(SectionTint.allCases) { tint in
                            Text(tint.name).tag(tint.rawValue)
                        }
                    }
                }
                Section {
                    Toggle("Show this section", isOn: edited({ !section.isHidden }, { section.isHidden = !$0 }))
                }
                extra()
            }
        }
    }
}

// MARK: - The safety plan

/// The safety plan as something to read: calm cards, in your order. Tap one
/// to change it.
struct SafetyPlanView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SafetyPlanSection.sortOrder) private var sections: [SafetyPlanSection]

    @Query private var contacts: [TrustedContact]
    @Query private var groundingTools: [GroundingTool]
    @Query private var goals: [PersonalGoal]
    @Environment(\.openURL) private var openURL

    @State private var editing: SafetyPlanSection?
    @State private var lastOpened: SafetyPlanSection?
    @State private var removing: SafetyPlanSection?
    @State private var confirmingRemove: SafetyPlanSection?
    @State private var runningTool: GroundingTool?
    @State private var showingGoals = false
    @State private var linkFailureMessage: String?
    @State private var sharing = false

    /// Sections that are not under another one that still exists. A section whose parent is gone shows as its own card.
    private var topLevel: [SafetyPlanSection] {
        let ids = Set(sections.map(\.id))
        return sections.filter { $0.parentID == nil || !ids.contains($0.parentID!) }
    }
    private var shown: [SafetyPlanSection] { topLevel.filter { !$0.isHidden } }
    private var hidden: [SafetyPlanSection] { sections.filter { $0.isHidden } }

    /// What sits directly under a section, in order, leaving out hidden ones.
    private func shownChildren(of parent: SafetyPlanSection) -> [SafetyPlanSection] {
        sections.filter { $0.parentID == parent.id && !$0.isHidden }
    }

    /// Everything under a section, at any depth.
    private func descendants(of parent: SafetyPlanSection) -> [SafetyPlanSection] {
        let direct = sections.filter { $0.parentID == parent.id }
        return direct + direct.flatMap { descendants(of: $0) }
    }

    /// How many levels a section is down: 0 for a card of its own.
    private func depth(of section: SafetyPlanSection) -> Int {
        var depth = 0
        var current = section
        while let parentID = current.parentID, let parent = sections.first(where: { $0.id == parentID }), depth < 10 {
            depth += 1
            current = parent
        }
        return depth
    }

    /// The sections that share this one's place: the other cards, or the other subheadings under the same section. In the
    /// order they are shown.
    private func siblings(of section: SafetyPlanSection) -> [SafetyPlanSection] {
        let ids = Set(sections.map(\.id))
        let parent = section.parentID.flatMap { ids.contains($0) ? $0 : nil }
        return sections.filter { other in
            let otherParent = other.parentID.flatMap { ids.contains($0) ? $0 : nil }
            return otherParent == parent
        }
    }

    private func canMove(_ section: SafetyPlanSection, by step: Int) -> Bool {
        let group = siblings(of: section)
        guard let index = group.firstIndex(where: { $0.id == section.id }) else { return false }
        return group.indices.contains(index + step)
    }

    /// Swaps this section's place with its neighbour's, by trading their positions. Nothing else changes order.
    private func move(_ section: SafetyPlanSection, by step: Int) {
        let group = siblings(of: section)
        guard let index = group.firstIndex(where: { $0.id == section.id }), group.indices.contains(index + step) else { return }
        let neighbour = group[index + step]
        let mine = section.sortOrder
        section.sortOrder = neighbour.sortOrder
        neighbour.sortOrder = mine
        // Two sections can share a position (hidden ones, or ones made before positions were kept apart), so a swap would
        // change nothing. Then the whole group is renumbered in its new order.
        if section.sortOrder == neighbour.sortOrder {
            var reordered = group
            reordered.swapAt(index, index + step)
            for (position, member) in reordered.enumerated() { member.sortOrder = position }
        }
        section.lastEditedAt = .now
        neighbour.lastEditedAt = .now
    }

    /// Where a section can go: not itself, not anything under it, and no deeper than a sub-subheading.
    private func parentChoices(for section: SafetyPlanSection) -> [SafetyPlanSection] {
        let blocked = Set(descendants(of: section).map(\.id) + [section.id])
        return sections.filter { !blocked.contains($0.id) && depth(of: $0) < 2 }
    }

    /// True when no shown section is marked for reminder quotes, which also
    /// covers the marked one being hidden or deleted.
    private var quotesAreOff: Bool {
        !sections.contains { $0.role == SafetyPlanSection.reasonsRole && !$0.isHidden }
    }

    var body: some View {
        Group {
            if sections.isEmpty {
                emptyBody
            } else {
                listBody
            }
        }
        .anchorBackground()
        .navigationTitle("Safety plan")
        .guideButton("plan.safety-plan", tab: .plan)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if !shown.isEmpty {
                    Button { sharing = true } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share your safety plan")
                }
                if shown.count > 1 {
                    Anchor.ReorderToolbarButton()
                }
                Anchor.AddToolbarButton(label: "Add a section") { addSection() }
            }
        }
        .sheet(isPresented: $sharing) {
            SafetyPlanShareSheet(
                sections: sections,
                resolver: SafetyPlanLinkResolver(people: contacts, tools: groundingTools, goals: goals)
            )
        }
        .fullScreenCover(item: $runningTool) { tool in
            GroundingToolStepRunnerView(tool: tool)
        }
        .sheet(isPresented: $showingGoals) {
            NavigationStack {
                PersonalGoalsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingGoals = false }
                        }
                    }
            }
        }
        .alert("Couldn't open that", isPresented: Binding(
            get: { linkFailureMessage != nil },
            set: { if !$0 { linkFailureMessage = nil } }
        )) {
            Button("OK", role: .cancel) { linkFailureMessage = nil }
        } message: {
            Text(linkFailureMessage ?? "")
        }
        .sheet(item: $editing, onDismiss: finishEditing) { section in
            CustomSectionEditor(
                section: section,
                deleteQuestion: deleteQuestion(for: section),
                onDelete: { removing = section }
            ) {
                Section("Subtitle") {
                    TextField("A line under the title (optional)", text: Binding(
                        get: { section.subtitle },
                        set: { section.subtitle = $0; section.lastEditedAt = .now }
                    ))
                }
                Section {
                    Picker("Sits under", selection: Binding(
                        get: { section.parentID },
                        set: { section.parentID = $0; section.lastEditedAt = .now }
                    )) {
                        Text("Nothing: its own card").tag(UUID?.none)
                        ForEach(parentChoices(for: section)) { choice in
                            Text(choice.title.isEmpty ? "Untitled" : choice.title).tag(Optional(choice.id))
                        }
                    }
                } footer: {
                    Text("Put this under another section to show it as a subheading inside that card.")
                }
                if siblings(of: section).count > 1 {
                    Section {
                        Button {
                            move(section, by: -1)
                        } label: {
                            Label("Move up", systemImage: "arrow.up")
                        }
                        .disabled(!canMove(section, by: -1))
                        Button {
                            move(section, by: 1)
                        } label: {
                            Label("Move down", systemImage: "arrow.down")
                        }
                        .disabled(!canMove(section, by: 1))
                    } header: {
                        Text("Order")
                    } footer: {
                        Text(section.parentID == nil
                             ? "Where this card sits among the others. You can also drag cards on the safety plan."
                             : "Where this subheading sits among the others under the same section.")
                    }
                }
                SafetyPlanItemsEditor(section: section)
                Section {
                    Toggle("Use this for reminder quotes", isOn: Binding(
                        get: { section.role == SafetyPlanSection.reasonsRole },
                        set: { setQuoteSource(section, $0) }
                    ))
                } footer: {
                    Text("Trigger window reminders can quote a line from here. Always your own words.")
                }
            }
        }
        .confirmationDialog(
            "Delete this section?",
            isPresented: Binding(get: { confirmingRemove != nil }, set: { if !$0 { confirmingRemove = nil } }),
            titleVisibility: .visible,
            presenting: confirmingRemove
        ) { section in
            Button("Delete section", role: .destructive) {
                deleteWithChildren(section)
                syncReminders()
            }
            Button("Keep it", role: .cancel) {}
        } message: { section in
            Text(deleteQuestion(for: section))
        }
    }

    // MARK: Screens

    private var emptyBody: some View {
        ScrollView {
            VStack(spacing: 12) {
                Anchor.EmptyState(
                    icon: "shield.fill",
                    title: "Your safety plan is empty",
                    message: "Write it once while you're calm, and it'll be here, ready to read, when you need it.",
                    actionTitle: "Start with four sections",
                    tint: Anchor.Theme.accent
                ) { startWithFour() }
                Button("Or add your own section") { addSection() }
                    .font(.footnote)
            }
            .padding()
        }
    }

    private var listBody: some View {
        List {
            ForEach(shown) { section in
                SafetyPlanCardView(
                    section: section,
                    resolver: SafetyPlanLinkResolver(people: contacts, tools: groundingTools, goals: goals),
                    childrenOf: { shownChildren(of: $0) },
                    onOpen: { open($0) },
                    onLink: { follow($0) }
                )
                .contextMenu {
                    Button {
                        addSubheading(under: section)
                    } label: {
                        Label("Add a subheading", systemImage: "text.append")
                    }
                }
                .swipeActions(edge: .leading) {
                    Button {
                        section.isHidden = true
                        section.lastEditedAt = .now
                        syncReminders()
                    } label: {
                        Label("Hide", systemImage: "eye.slash")
                    }
                    .tint(.gray)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        confirmingRemove = section
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .anchorCardRow()
            }
            .onMove(perform: move)

            if !hidden.isEmpty {
                Section {
                    ForEach(hidden) { section in
                        Button {
                            show(section)
                        } label: {
                            Label(section.title.isEmpty ? "Untitled" : section.title, systemImage: "plus.circle")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityHint("Shows this section again")
                    }
                } header: {
                    Text("Hidden")
                }
                .listRowBackground(Color.clear)
            }

            VStack(spacing: 6) {
                if quotesAreOff {
                    Text("Reminder quotes are off. Open a section and turn on Use this for reminder quotes.")
                        .multilineTextAlignment(.center)
                }
                if let latest = sections.map(\.lastEditedAt).max() {
                    Text("Last updated \(latest.formatted(date: .abbreviated, time: .omitted))")
                }
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
    }

    // MARK: Actions

    private func open(_ section: SafetyPlanSection) {
        lastOpened = section
        editing = section
    }

    private func nextOrder() -> Int {
        (sections.map(\.sortOrder).max() ?? -1) + 1
    }

    private func addSection() {
        let new = SafetyPlanSection(sortOrder: nextOrder())
        modelContext.insert(new)
        open(new)
    }

    /// What happens when a linked item is tapped: a call or a web page goes to the phone, a grounding tool runs, and a goal
    /// opens the goals screen.
    private func follow(_ target: SafetyPlanLinkResolver.Target) {
        switch target {
        case .call(let number):
            if let url = URL(string: "tel:" + number) { openURL(url) }
        case .url(let url):
            openURL(url)
        case .tool(let tool):
            switch tool.kind {
            case .physicalAction:
                runningTool = tool
            case .deepLink:
                DeepLinkOpener.open(tool.deepLink) { message in linkFailureMessage = message }
            }
        case .goals:
            showingGoals = true
        }
    }

    /// A new section that sits under another, shown as a subheading inside its card.
    private func addSubheading(under parent: SafetyPlanSection) {
        let new = SafetyPlanSection(iconName: parent.iconName, tintName: parent.tintName,
                                    sortOrder: nextOrder(), parentID: parent.id)
        modelContext.insert(new)
        open(new)
    }

    /// A section goes with everything that sits under it.
    private func deleteWithChildren(_ section: SafetyPlanSection) {
        for child in descendants(of: section) { modelContext.delete(child) }
        modelContext.delete(section)
    }

    private func startWithFour() {
        for section in SafetyPlanSections.makeSections() { modelContext.insert(section) }
    }

    private func show(_ section: SafetyPlanSection) {
        section.isHidden = false
        section.sortOrder = nextOrder()
        section.lastEditedAt = .now
        syncReminders()
    }

    /// Reordering moves the shown sections; hidden ones stay after them.
    private func move(from offsets: IndexSet, to destination: Int) {
        var reordered = shown
        reordered.move(fromOffsets: offsets, toOffset: destination)
        for (index, section) in (reordered + hidden).enumerated() { section.sortOrder = index }
    }

    /// Only one section can be the source of reminder quotes, so choosing one
    /// clears the mark from the others.
    private func setQuoteSource(_ section: SafetyPlanSection, _ on: Bool) {
        if on {
            for other in sections where other.role == SafetyPlanSection.reasonsRole { other.role = "" }
            section.role = SafetyPlanSection.reasonsRole
        } else {
            section.role = ""
        }
        section.lastEditedAt = .now
    }

    private func deleteQuestion(for section: SafetyPlanSection) -> String {
        let under = descendants(of: section).isEmpty ? "" : " Everything under it goes too."
        if section.role == SafetyPlanSection.reasonsRole {
            return "Delete this section? What is written in it goes too, and reminder quotes will be off until you choose another section." + under
        }
        return "Delete this section? What is written in it goes too." + under
    }

    /// Runs once the editor has closed, so a sheet never reads a section that
    /// is already gone. A section added and left with no name and no words is
    /// dropped.
    private func finishEditing() {
        let deleting = removing
        removing = nil
        let opened = lastOpened
        lastOpened = nil
        if let deleting {
            deleteWithChildren(deleting)
        } else if let opened, opened.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  opened.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  opened.subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            modelContext.delete(opened)
        }
        syncReminders()
    }

    /// Reminder quotes come from one section, so any change to which one
    /// (or to what it says) is passed on to the scheduled reminders.
    private func syncReminders() {
        NotificationScheduler.resyncTriggerWindows(using: modelContext)
    }
}


/// One section as a card: its heading, subtitle and words, then anything that sits under it as subheadings, each with its
/// own subtitle and words, to any depth. Tap the heading area of any of them to change that one.
struct SafetyPlanCardView: View {
    let section: SafetyPlanSection
    let resolver: SafetyPlanLinkResolver
    let childrenOf: (SafetyPlanSection) -> [SafetyPlanSection]
    let onOpen: (SafetyPlanSection) -> Void
    let onLink: (SafetyPlanLinkResolver.Target) -> Void

    var body: some View {
        let tint = SectionTint.named(section.tintName).color
        Anchor.Card(accentColor: tint) {
            SafetyPlanBlockView(section: section, depth: 0, tint: tint, resolver: resolver,
                                childrenOf: childrenOf, onOpen: onOpen, onLink: onLink)
        }
    }
}

private struct SafetyPlanBlockView: View {
    let section: SafetyPlanSection
    let depth: Int
    let tint: Color
    let resolver: SafetyPlanLinkResolver
    let childrenOf: (SafetyPlanSection) -> [SafetyPlanSection]
    let onOpen: (SafetyPlanSection) -> Void
    let onLink: (SafetyPlanLinkResolver.Target) -> Void

    var body: some View {
        let children = childrenOf(section)
        let items = section.items
        let fields = section.fields
        let words = section.text.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: 10) {
            Button { onOpen(section) } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        if depth == 0 {
                            Anchor.SectionHeader(icon: section.iconName, title: section.title.isEmpty ? "Untitled" : section.title, tint: tint)
                        } else {
                            Label(section.title.isEmpty ? "Untitled" : section.title, systemImage: section.iconName)
                                .font(.system(depth == 1 ? .subheadline : .footnote, design: .rounded).weight(.semibold))
                                .foregroundStyle(tint)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "pencil")
                            .font(.footnote)
                            .foregroundStyle(.tertiary)
                    }
                    if !section.subtitle.isEmpty {
                        Text(section.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !words.isEmpty {
                        Text(words)
                            .font(.system(depth == 0 ? .body : .subheadline, design: .rounded))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if depth == 0 && children.isEmpty && items.isEmpty {
                        Text("Nothing added yet.")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the editor")

            if !items.isEmpty {
                // Outside the button above, so a linked item can be tapped on its own.
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(items) { item in
                        SafetyPlanItemRow(item: item, fields: fields, resolver: resolver, tint: tint,
                                          onLink: onLink, onEdit: { onOpen(section) })
                    }
                }
            }

            ForEach(children) { child in
                AnyView(
                    SafetyPlanBlockView(section: child, depth: depth + 1, tint: tint, resolver: resolver,
                                        childrenOf: childrenOf, onOpen: onOpen, onLink: onLink)
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(tint.opacity(0.35)).frame(width: 2)
                        }
                )
            }
        }
    }
}


/// Finds what an item's link points at, using the people, grounding tools and goals that are in Anchor right now, so a
/// linked item always shows the current name and never a stale copy.
struct SafetyPlanLinkResolver {
    let people: [TrustedContact]
    let tools: [GroundingTool]
    let goals: [PersonalGoal]

    enum Target {
        case call(String)
        case url(URL)
        case tool(GroundingTool)
        case goals
    }

    struct Resolved {
        var title: String
        var detail: String?
        var symbol: String
        var target: Target?
        /// True when the person, tool or goal it pointed at has been deleted.
        var missing = false
    }

    func resolve(_ link: String?) -> Resolved? {
        guard let parts = SafetyPlanLink.parts(link) else { return nil }
        switch parts.kind {
        case "person":
            guard let id = UUID(uuidString: parts.payload) else { return nil }
            guard let person = people.first(where: { $0.id == id }) else {
                return Resolved(title: "A person who is no longer in Anchor", detail: nil, symbol: "person.fill.questionmark", target: nil, missing: true)
            }
            let number = person.dialableNumber
            return Resolved(title: person.name.isEmpty ? "Unnamed person" : person.name,
                            detail: person.phoneNumber.isEmpty ? nil : person.phoneNumber,
                            symbol: "person.fill", target: number.isEmpty ? nil : .call(number))
        case "tool":
            guard let id = UUID(uuidString: parts.payload) else { return nil }
            guard let tool = tools.first(where: { $0.id == id }) else {
                return Resolved(title: "A grounding tool that is no longer in Anchor", detail: nil, symbol: "leaf", target: nil, missing: true)
            }
            return Resolved(title: tool.title.isEmpty ? "Untitled tool" : tool.title, detail: nil,
                            symbol: tool.kind == .deepLink ? "arrow.up.forward.app.fill" : "leaf.fill", target: .tool(tool))
        case "goal":
            guard let id = UUID(uuidString: parts.payload) else { return nil }
            guard let goal = goals.first(where: { $0.id == id }) else {
                return Resolved(title: "A goal that is no longer in Anchor", detail: nil, symbol: "target", target: nil, missing: true)
            }
            return Resolved(title: goal.title.isEmpty ? "Untitled goal" : goal.title,
                            detail: goal.why.isEmpty ? nil : goal.why, symbol: "target", target: .goals)
        case "url":
            guard let url = URL(string: parts.payload), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
            return Resolved(title: url.host ?? parts.payload, detail: nil, symbol: "safari", target: .url(url))
        case "tel":
            let number = parts.payload.filter { $0.isNumber || $0 == "+" || $0 == "*" || $0 == "#" }
            return Resolved(title: parts.payload, detail: nil, symbol: "phone.fill", target: number.isEmpty ? nil : .call(number))
        default:
            return nil
        }
    }
}

/// One listed item as it reads on a card: its title, the answers to the section's entry format, and its note. An item
/// with a link is also a button that follows the link.
private struct SafetyPlanItemRow: View {
    let item: SafetyPlanItem
    let fields: [SafetyPlanField]
    let resolver: SafetyPlanLinkResolver
    let tint: Color
    let onLink: (SafetyPlanLinkResolver.Target) -> Void
    let onEdit: () -> Void

    private var answered: [(name: String, value: String)] {
        fields.compactMap { field in
            let value = item.answer(for: field.id).trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? nil : (field.name.isEmpty ? "Field" : field.name, value)
        }
    }

    var body: some View {
        let resolved = resolver.resolve(item.link)
        VStack(alignment: .leading, spacing: 2) {
            if let resolved {
                linkedLine(resolved)
            } else {
                plainLine
            }
            ForEach(answered.indices, id: \.self) { index in
                Text("\(answered[index].name): \(answered[index].value)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !item.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(item.note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            if let target = resolved?.target { onLink(target) } else { onEdit() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(resolved?.target != nil ? .isButton : [])
    }

    private var plainLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\u{2022}")
                .foregroundStyle(.secondary)
            Text(item.title.isEmpty ? "Untitled item" : item.title)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func linkedLine(_ resolved: SafetyPlanLinkResolver.Resolved) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: resolved.symbol)
                .foregroundStyle(resolved.missing ? Color.secondary : tint)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(!item.title.isEmpty && !resolved.missing ? item.title : resolved.title)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(resolved.missing ? Color.secondary : Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail = resolved.detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if resolved.target != nil {
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

/// The Form sections for what a section is for, its entry format, and its items. Items can point at a person, a grounding
/// tool or a goal in Anchor, or at a web address or phone number outside it.
private struct SafetyPlanItemsEditor: View {
    let section: SafetyPlanSection

    @Query private var contacts: [TrustedContact]
    @Query private var groundingTools: [GroundingTool]
    @Query private var goals: [PersonalGoal]

    private var items: Binding<[SafetyPlanItem]> {
        Binding(get: { section.items }, set: { section.items = $0; section.lastEditedAt = .now })
    }

    private var fields: Binding<[SafetyPlanField]> {
        Binding(get: { section.fields }, set: { section.fields = $0; section.lastEditedAt = .now })
    }

    private var resolver: SafetyPlanLinkResolver {
        SafetyPlanLinkResolver(people: contacts, tools: groundingTools, goals: goals)
    }

    /// Ready-made formats to start from. Each can be changed afterwards.
    private static let presets: [(name: String, fields: [String])] = [
        ("A person: phone, when to contact", ["Phone", "When to contact them"]),
        ("A place: address, why it helps", ["Address", "Why it helps"]),
        ("Something to do: how long, what I need", ["How long", "What I need"]),
        ("A medicine: dose, when", ["Dose", "When"])
    ]

    private var kind: SafetyPlanKind { section.kind }
    private var showsItems: Bool { kind != .text || !section.items.isEmpty }
    private var showsFormat: Bool { kind == .list || !section.fields.isEmpty }

    private func answer(_ itemID: UUID, _ fieldID: UUID) -> Binding<String> {
        Binding(
            get: { section.items.first(where: { $0.id == itemID })?.answer(for: fieldID) ?? "" },
            set: { new in
                var list = section.items
                guard let index = list.firstIndex(where: { $0.id == itemID }) else { return }
                list[index].setAnswer(new, for: fieldID)
                section.items = list
                section.lastEditedAt = .now
            }
        )
    }

    private func setLink(_ itemID: UUID, _ link: String?) {
        var list = section.items
        guard let index = list.firstIndex(where: { $0.id == itemID }) else { return }
        list[index].link = link
        section.items = list
        section.lastEditedAt = .now
    }

    /// The part of a typed (outside) link that the person sees and edits, without the "url:" or "tel:" in front.
    private func outsideText(_ itemID: UUID) -> Binding<String> {
        Binding(
            get: {
                guard let item = section.items.first(where: { $0.id == itemID }),
                      let parts = SafetyPlanLink.parts(item.link), parts.kind == "url" || parts.kind == "tel" else { return "" }
                return parts.payload
            },
            set: { new in
                let trimmed = new.trimmingCharacters(in: .whitespacesAndNewlines)
                let digits = trimmed.filter { $0.isNumber || " +()-*#".contains($0) }
                // Digits and phone punctuation only: a phone number. Anything else: a web address.
                let link = trimmed.isEmpty ? nil : (digits.count == trimmed.count ? SafetyPlanLink.phone(trimmed) : SafetyPlanLink.website(trimmed))
                setLink(itemID, link)
            }
        )
    }

    private func addLinked(_ link: String) {
        items.wrappedValue.append(SafetyPlanItem(link: link))
    }

    var body: some View {
        Group {
            Section {
                Picker("This section is", selection: Binding(
                    get: { section.kind },
                    set: { section.kind = $0; section.lastEditedAt = .now }
                )) {
                    ForEach(SafetyPlanKind.allCases) { kind in
                        Label(kind.label, systemImage: kind.symbol).tag(kind)
                    }
                }
                .pickerStyle(.menu)
            } footer: {
                Text("Words is just your own writing. A list holds items, each with a note. People, Grounding tools and Goals point at the ones you already have in Anchor, so the name and number are always the current ones. Changing this never deletes anything.")
            }

            if showsFormat {
                Section {
                    ForEach(fields) { $field in
                        TextField("Field name, such as Phone", text: $field.name)
                    }
                    .onDelete { offsets in
                        fields.wrappedValue.remove(atOffsets: offsets)
                    }
                    Button {
                        fields.wrappedValue.append(SafetyPlanField())
                    } label: {
                        Label("Add a field", systemImage: "plus.circle.fill")
                    }
                    Menu {
                        ForEach(Self.presets.indices, id: \.self) { index in
                            Button(Self.presets[index].name) {
                                fields.wrappedValue = Self.presets[index].fields.map { SafetyPlanField(name: $0) }
                            }
                        }
                    } label: {
                        Label("Start from a ready-made format", systemImage: "rectangle.3.group")
                    }
                } header: {
                    Text("Entry format")
                } footer: {
                    Text("The fields every item in this section has, such as a name, a phone number or when to use it. Leave it empty for plain items. Changing the format keeps what you already wrote under each field name.")
                }
            }

            if showsItems {
                Section {
                    ForEach(items) { $item in
                        itemEditor($item)
                    }
                    .onDelete { offsets in
                        items.wrappedValue.remove(atOffsets: offsets)
                    }
                    .onMove { source, destination in
                        items.wrappedValue.move(fromOffsets: source, toOffset: destination)
                    }
                    addButtons
                } header: {
                    HStack {
                        Text("Items")
                        Spacer()
                        if !section.items.isEmpty {
                            EditButton()
                                .font(.footnote)
                        }
                    }
                } footer: {
                    Text("Swipe an item to delete it, or use Edit to put them in order.")
                }
            }
        }
    }

    @ViewBuilder
    private func itemEditor(_ item: Binding<SafetyPlanItem>) -> some View {
        let resolved = resolver.resolve(item.wrappedValue.link)
        VStack(alignment: .leading, spacing: 8) {
            if let resolved, SafetyPlanLink.isInside(item.wrappedValue.link) {
                HStack {
                    Label(resolved.title, systemImage: resolved.symbol)
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .foregroundStyle(resolved.missing ? Color.secondary : Color.primary)
                    Spacer()
                    Button("Unlink") { setLink(item.wrappedValue.id, nil) }
                        .font(.footnote)
                        .buttonStyle(.borderless)
                }
            } else {
                TextField("Item", text: item.title)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                ForEach(fields.wrappedValue) { field in
                    TextField(field.name.isEmpty ? "Field" : field.name, text: answer(item.wrappedValue.id, field.id))
                        .font(.subheadline)
                }
                TextField("A website or phone number to open (optional)", text: outsideText(item.wrappedValue.id))
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                linkMenu(item.wrappedValue.id)
            }
            TextField("A note (optional)", text: item.note, axis: .vertical)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    /// Points an item at a person, a grounding tool or a goal that is already in Anchor.
    private func linkMenu(_ itemID: UUID) -> some View {
        Menu {
            if !contacts.isEmpty {
                Menu("A person") {
                    ForEach(contacts) { person in
                        Button(person.name.isEmpty ? "Unnamed person" : person.name) { setLink(itemID, SafetyPlanLink.person(person.id)) }
                    }
                }
            }
            if !groundingTools.isEmpty {
                Menu("A grounding tool") {
                    ForEach(groundingTools) { tool in
                        Button(tool.title.isEmpty ? "Untitled tool" : tool.title) { setLink(itemID, SafetyPlanLink.tool(tool.id)) }
                    }
                }
            }
            if !goals.isEmpty {
                Menu("A goal") {
                    ForEach(goals) { goal in
                        Button(goal.title.isEmpty ? "Untitled goal" : goal.title) { setLink(itemID, SafetyPlanLink.goal(goal.id)) }
                    }
                }
            }
        } label: {
            Label("Link to something in Anchor", systemImage: "link")
                .font(.footnote)
        }
        .disabled(contacts.isEmpty && groundingTools.isEmpty && goals.isEmpty)
    }

    /// What the Add button offers depends on what the section is for.
    @ViewBuilder
    private var addButtons: some View {
        switch kind {
        case .people:
            addMenu(label: "Add a person", symbol: "person.badge.plus",
                    entries: contacts.map { ($0.name.isEmpty ? "Unnamed person" : $0.name, SafetyPlanLink.person($0.id)) },
                    empty: "Add people in Plan first, under Contacts.")
        case .tools:
            addMenu(label: "Add a grounding tool", symbol: "leaf.fill",
                    entries: groundingTools.map { ($0.title.isEmpty ? "Untitled tool" : $0.title, SafetyPlanLink.tool($0.id)) },
                    empty: "Add grounding tools in Plan first.")
        case .goals:
            addMenu(label: "Add a goal", symbol: "target",
                    entries: goals.map { ($0.title.isEmpty ? "Untitled goal" : $0.title, SafetyPlanLink.goal($0.id)) },
                    empty: "Add goals first, under Goals.")
        case .text, .list:
            Button {
                items.wrappedValue.append(SafetyPlanItem())
            } label: {
                Label("Add an item", systemImage: "plus.circle.fill")
            }
        }
    }

    /// Lists what is in Anchor and not yet in this section, and adds the one picked.
    private func addMenu(label: String, symbol: String, entries: [(String, String)], empty: String) -> some View {
        let already = Set(section.items.compactMap(\.link))
        let choices = entries.filter { !already.contains($0.1) }
        return Group {
            if choices.isEmpty {
                Text(entries.isEmpty ? empty : "Everything you have is already here.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Menu {
                    ForEach(choices.indices, id: \.self) { index in
                        Button(choices[index].0) { addLinked(choices[index].1) }
                    }
                } label: {
                    Label(label, systemImage: symbol)
                }
            }
        }
    }
}


// MARK: - Sharing the safety plan on its own

/// The safety plan, and nothing else from Anchor, as lines that can become plain text or a PDF. What is hidden in the plan
/// is left out. A linked person, tool or goal is written with its current name, and a goal with the reason you gave for it.
enum SafetyPlanExport {
    enum Style { case title, heading, subheading, subsubheading, subtitle, body, item, detail, note }

    struct Line {
        var style: Style
        var depth: Int
        var text: String
    }

    struct Options {
        /// Phone numbers, web addresses and the reason written for a goal.
        var includeContactDetails = true
        /// The note on each item.
        var includeNotes = true
    }

    static func lines(sections: [SafetyPlanSection], resolver: SafetyPlanLinkResolver, options: Options, shared: Date = .now) -> [Line] {
        var lines: [Line] = [
            Line(style: .title, depth: 0, text: "My safety plan"),
            Line(style: .detail, depth: 0, text: "Shared on " + shared.formatted(.dateTime.day().month(.wide).year()) + ", from Anchor.")
        ]
        let ids = Set(sections.map(\.id))
        let top = sections.filter { !$0.isHidden && ($0.parentID == nil || !ids.contains($0.parentID!)) }
        for section in top {
            add(section, depth: 0, all: sections, resolver: resolver, options: options, into: &lines)
        }
        return lines
    }

    private static func add(_ section: SafetyPlanSection, depth: Int, all: [SafetyPlanSection], resolver: SafetyPlanLinkResolver,
                            options: Options, into lines: inout [Line]) {
        let heading: Style = depth == 0 ? .heading : (depth == 1 ? .subheading : .subsubheading)
        lines.append(Line(style: heading, depth: depth, text: section.title.isEmpty ? "Untitled" : section.title))
        if !section.subtitle.isEmpty { lines.append(Line(style: .subtitle, depth: depth, text: section.subtitle)) }
        let words = section.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !words.isEmpty { lines.append(Line(style: .body, depth: depth, text: words)) }

        let fields = section.fields
        for item in section.items {
            let resolved = resolver.resolve(item.link)
            var title = item.title.isEmpty ? "Untitled item" : item.title
            var detail: String?
            if let resolved {
                title = (!item.title.isEmpty && !resolved.missing) ? item.title : resolved.title
                if options.includeContactDetails { detail = resolved.detail }
            }
            lines.append(Line(style: .item, depth: depth, text: title))
            if let detail { lines.append(Line(style: .detail, depth: depth, text: detail)) }
            for field in fields {
                let value = item.answer(for: field.id).trimmingCharacters(in: .whitespacesAndNewlines)
                if value.isEmpty { continue }
                if !options.includeContactDetails && isContactDetail(field.name) { continue }
                lines.append(Line(style: .detail, depth: depth, text: (field.name.isEmpty ? "Field" : field.name) + ": " + value))
            }
            let note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
            if options.includeNotes && !note.isEmpty { lines.append(Line(style: .note, depth: depth, text: note)) }
        }

        for child in all where child.parentID == section.id && !child.isHidden {
            add(child, depth: depth + 1, all: all, resolver: resolver, options: options, into: &lines)
        }
    }

    /// Fields that are named like a phone number or address are left out when contact details are left out.
    private static func isContactDetail(_ name: String) -> Bool {
        let lower = name.lowercased()
        return ["phone", "number", "mobile", "address", "email", "website", "link"].contains { lower.contains($0) }
    }

    // MARK: Plain text

    static func plainText(_ lines: [Line]) -> String {
        var out: [String] = []
        for line in lines {
            let indent = String(repeating: "  ", count: line.depth)
            switch line.style {
            case .title:
                out.append(line.text.uppercased())
            case .heading, .subheading, .subsubheading:
                out.append("")
                out.append(indent + line.text)
            case .subtitle:
                out.append(indent + line.text)
            case .body:
                out.append(contentsOf: line.text.split(separator: "\n", omittingEmptySubsequences: false).map { indent + $0 })
            case .item:
                out.append(indent + "\u{2022} " + line.text)
            case .detail:
                out.append(indent + "   " + line.text)
            case .note:
                out.append(indent + "   " + line.text)
            }
        }
        return out.joined(separator: "\n")
    }

    // MARK: PDF

    private static func attributed(_ lines: [Line]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for line in lines {
            let font: UIFont
            var color = UIColor.black
            let before: CGFloat
            switch line.style {
            case .title: font = .systemFont(ofSize: 22, weight: .bold); before = 0
            case .heading: font = .systemFont(ofSize: 16, weight: .bold); before = 16
            case .subheading: font = .systemFont(ofSize: 14, weight: .bold); before = 10
            case .subsubheading: font = .systemFont(ofSize: 13, weight: .semibold); before = 8
            case .subtitle: font = .italicSystemFont(ofSize: 12); color = .darkGray; before = 0
            case .body: font = .systemFont(ofSize: 12); before = 4
            case .item: font = .systemFont(ofSize: 12, weight: .semibold); before = 5
            case .detail: font = .systemFont(ofSize: 11); color = .darkGray; before = 0
            case .note: font = .italicSystemFont(ofSize: 10.5); color = .darkGray; before = 0
            }
            let paragraph = NSMutableParagraphStyle()
            let indent = CGFloat(line.depth) * 16 + ((line.style == .detail || line.style == .note) ? 12 : 0)
            paragraph.firstLineHeadIndent = indent
            paragraph.headIndent = indent
            paragraph.paragraphSpacingBefore = before
            let text = (line.style == .item ? "\u{2022} " : "") + line.text
            result.append(NSAttributedString(string: text + "\n", attributes: [.font: font, .foregroundColor: color, .paragraphStyle: paragraph]))
        }
        return result
    }

    /// Makes the PDF in a temporary folder, A4, as many pages as it needs, or nil if it could not be written.
    static func makePDF(_ lines: [Line]) -> URL? {
        let page = SafetyPlanPageRenderer.paper
        let renderer = SafetyPlanPageRenderer()
        renderer.addPrintFormatter(UISimpleTextPrintFormatter(attributedText: attributed(lines)), startingAtPageAt: 0)
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: renderer.numberOfPages))
        for index in 0..<renderer.numberOfPages {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: index, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("anchor-export-\(UUID().uuidString)", isDirectory: true)
        let url = folder.appendingPathComponent("Safety plan.pdf")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

/// An A4 page with a margin, for the PDF.
private final class SafetyPlanPageRenderer: UIPrintPageRenderer {
    static let paper = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    override var paperRect: CGRect { Self.paper }
    override var printableRect: CGRect { Self.paper.insetBy(dx: 48, dy: 54) }
}

/// Choose what goes out, read it as it will be sent, then share it as text or a PDF. Nothing is made or sent until a share
/// button is pressed, and nothing from Anchor but the safety plan is in it.
private struct SafetyPlanShareSheet: View {
    let sections: [SafetyPlanSection]
    let resolver: SafetyPlanLinkResolver

    @Environment(\.dismiss) private var dismiss
    @State private var includeContactDetails = true
    @State private var includeNotes = true
    @State private var shareURL: IdentifiableURL?
    @State private var failed = false

    private var lines: [SafetyPlanExport.Line] {
        SafetyPlanExport.lines(
            sections: sections,
            resolver: resolver,
            options: SafetyPlanExport.Options(includeContactDetails: includeContactDetails, includeNotes: includeNotes)
        )
    }

    var body: some View {
        let text = SafetyPlanExport.plainText(lines)
        NavigationStack {
            Form {
                Section {
                    Toggle("Phone numbers and web addresses", isOn: $includeContactDetails)
                    Toggle("Notes on items", isOn: $includeNotes)
                } header: {
                    Text("What goes in")
                } footer: {
                    Text("Sections you have hidden are never included. Only the safety plan is shared: nothing else from Anchor.")
                }

                Section("How it will read") {
                    Text(text)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                }

                Section {
                    ShareLink(item: text) {
                        Label("Share as text", systemImage: "text.alignleft")
                    }
                    Button {
                        if let url = SafetyPlanExport.makePDF(lines) {
                            shareURL = IdentifiableURL(url: url)
                        } else {
                            failed = true
                        }
                    } label: {
                        Label("Share as a PDF", systemImage: "doc.richtext")
                    }
                }
            }
            .navigationTitle("Share your safety plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(item: $shareURL) { wrapped in
                ShareSheet(activityItems: [wrapped.url])
            }
            .alert("Could not make the PDF", isPresented: $failed) {
                Button("OK", role: .cancel) {}
            }
        }
    }
}
