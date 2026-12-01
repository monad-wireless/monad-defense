import SwiftUI

// The app prepares one person for one defense. Its tabs are the steps of that
// work, in order: see what is due today, learn the thesis in the course, drill
// it with the decks, read the progress. The tools that curate the claim graph
// and the phone texts (IP-151, IP-161, IP-172) stay in the app behind the last
// tab, because they are another job.
//
// `.sidebarAdaptable` keeps the tab bar on a phone and becomes a sidebar on an
// iPad and a Mac. The Go menu (⌘1–⌘5) reaches the same selection through a
// focused scene value, so each window switches its own tabs.
struct RootView: View {
    @State private var selection = RootView.initialTab
    @State private var course = CourseStore()
    /// The Desk server sheet, from ⌘, (Settings). Curate keeps its own button.
    @State private var serverSheet = false
    @Environment(\.openURL) private var openURL

    enum TabID: String, CaseIterable {
        case today, course, decks, progress, tools

        var title: String {
            switch self {
            case .today: "Today"
            case .course: "Course"
            case .decks: "Decks"
            case .progress: "Progress"
            case .tools: "Tools"
            }
        }

        var symbol: String {
            switch self {
            case .today: "sun.max"
            case .course: "book.pages"
            case .decks: "square.stack.3d.up"
            case .progress: "chart.bar.xaxis"
            case .tools: "wrench.and.screwdriver"
            }
        }
    }

    var body: some View {
        TabView(selection: $selection) {
            Tab(TabID.today.title, systemImage: TabID.today.symbol, value: TabID.today) {
                TodayView { route in
                    course.request = route
                    selection = .course
                }
            }
            Tab(TabID.course.title, systemImage: TabID.course.symbol, value: TabID.course) {
                GuideView()
            }
            Tab(TabID.decks.title, systemImage: TabID.decks.symbol, value: TabID.decks) {
                TracksView()
            }
            Tab(TabID.progress.title, systemImage: TabID.progress.symbol, value: TabID.progress) {
                StatsView()
            }
            Tab(TabID.tools.title, systemImage: TabID.tools.symbol, value: TabID.tools) {
                ToolsView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Theme.accent)
        .environment(course)
        .focusedSceneValue(\.rootTab, $selection)
        .focusedSceneValue(\.deskServerSheet, $serverSheet)
        .sheet(isPresented: $serverSheet) { ConnectionSheet() }
        .onAppear {
            MacWindow.configure()
            #if DEBUG
            DebugRouter.snapshotIfAsked()
            #endif
        }
        .onOpenURL(perform: open)
    }

    /// A universal link from the thesis reader (`ThesisLinks`): the course step
    /// that explains that `\label`. A label no step explains goes back to the
    /// reader in the browser, so the link never ends on nothing.
    private func open(_ url: URL) {
        guard let label = ThesisLinks.label(from: url) else { return }
        if let hit = course.guide?.locate(label: label) {
            course.request = LessonRoute(lessonID: hit.lesson.id, start: hit.index)
            selection = .course
        } else if let reader = ThesisLinks.reader(target: label) {
            openURL(reader)
        }
    }

    private static var initialTab: TabID {
        #if DEBUG
        if let tab = DebugRouter.demoTab {
            if let id = TabID(rawValue: tab) { return id }
            // The names of the tabs before 2026-11-30, kept for the screenshot scripts.
            if tab == "curate" || tab == "library" { return .tools }
            if tab == "defense" { return .today }
        }
        if DebugRouter.demoPaper != nil { return .tools }
        if DebugRouter.demoGuideStepID != nil { return .course }
        #endif
        return .today
    }
}

extension FocusedValues {
    /// The focused window's tab, for the Go menu.
    @Entry var rootTab: Binding<RootView.TabID>?
    /// The focused window's Desk server sheet, for Settings (⌘,).
    @Entry var deskServerSheet: Binding<Bool>?
}

/// Settings is the Desk server: the one thing this app is configured with.
struct DeskCommands: Commands {
    @FocusedBinding(\.deskServerSheet) private var serverSheet

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Desk Server…") { serverSheet = true }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(serverSheet == nil)
        }
    }
}

/// The Go menu. On iPad it lists the same commands in the ⌘-hold overlay.
struct RootCommands: Commands {
    @FocusedBinding(\.rootTab) private var tab

    var body: some Commands {
        CommandMenu("Go") {
            ForEach(Array(RootView.TabID.allCases.enumerated()), id: \.element) { i, id in
                Button(id.title) { tab = id }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
                    .disabled(tab == nil)
            }
        }
    }
}

#Preview {
    RootView()
}
