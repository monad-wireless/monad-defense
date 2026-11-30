import SwiftUI

/// The Course tab: the thesis figure by figure, formula by formula and
/// hypothesis by hypothesis, in reading order from school level.
///
/// One split view serves every width. In a wide window (the Mac, an iPad) the
/// modules and lessons are a sidebar and the lesson reads beside it. On a
/// phone the same list pushes the lesson. The search field finds any step or
/// card by its text, a figure number included.
struct GuideView: View {
    @Environment(CourseStore.self) private var course
    @Environment(StudyStore.self) private var store
    @State private var selection: LessonRoute?
    @State private var query = ""
    @State private var session: StudySession?
    @State private var reader: Card?

    var body: some View {
        NavigationSplitView {
            Group {
                if let guide = course.guide {
                    sidebar(guide)
                } else {
                    ContentUnavailableView(
                        "No course bundled",
                        systemImage: "function",
                        description: Text("Run `monad-knowledge edu guide compile` in the research repo and rebuild."))
                }
            }
            .navigationTitle("Course")
            .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 440)
        } detail: {
            if let route = selection, let lesson = course.lesson(route.lessonID) {
                LessonView(lesson: lesson, module: course.guide?.module(of: lesson), startIndex: route.start) { next in
                    selection = LessonRoute(lessonID: next.id)
                }
                .id(route)
            } else if let guide = course.guide {
                CourseOverview(guide: guide) { selection = $0 }
            }
        }
        .environment(course.readState)
        .fullScreenCover(item: $session) { SessionView(session: $0) }
        .sheet(item: $reader) { CardReaderView(card: $0) }
        .onAppear(perform: openRequested)
        .onChange(of: course.request) { openRequested() }
    }

    /// A lesson asked for by another screen, or by a DEBUG launch argument
    /// (`-DemoGuideStep <id>` opens the lesson that holds that step, at it).
    private func openRequested() {
        if let request = course.request {
            selection = request
            course.request = nil
            return
        }
        #if DEBUG
        if selection == nil, let id = DebugRouter.demoGuideStepID, let hit = course.guide?.locate(step: id) {
            selection = LessonRoute(lessonID: hit.lesson.id, start: hit.index)
        }
        #endif
    }

    // MARK: Sidebar

    private func sidebar(_ guide: ThesisGuide) -> some View {
        List(selection: $selection) {
            if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                searchResults(guide)
            } else {
                Section {
                    progressHeader(guide)
                }
                ForEach(guide.modules) { module in
                    Section {
                        ForEach(module.lessons) { lesson in
                            lessonRow(lesson).tag(LessonRoute(lessonID: lesson.id))
                        }
                    } header: {
                        moduleHeader(module)
                    }
                }
            }
        }
        .searchable(text: $query, placement: .sidebar, prompt: "Find a figure, a formula, a term")
    }

    private func progressHeader(_ guide: ThesisGuide) -> some View {
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: course.progress, tint: Theme.accent, lineWidth: 5)
                Image(systemName: "function")
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(guide.title)
                    .font(.headline)
                Text("\(course.stepsRead)/\(guide.stepCount) steps read · thesis revision \(guide.thesisRevision)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func moduleHeader(_ module: GuideModule) -> some View {
        let cards = store.cards(forModule: module.id)
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(module.code) · \(module.title)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(module.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .textCase(nil)
            Spacer()
            if !cards.isEmpty {
                Button {
                    session = store.moduleSession(module.id, title: "Drill \(module.code)")
                } label: {
                    Label("Drill", systemImage: "rectangle.on.rectangle.angled")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .textCase(nil)
                .help("Review \(cards.count) cards of this module, weakest first")
            }
        }
    }

    private func lessonRow(_ lesson: GuideLesson) -> some View {
        let done = course.readState.readCount(lesson.steps)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(lesson.title)
                    .font(.subheadline)
                Spacer()
                Text("\(done)/\(lesson.steps.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(done == lesson.steps.count ? Theme.accent : .secondary)
            }
            if !lesson.thesis.isEmpty {
                Text(lesson.thesis)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Search

    @ViewBuilder
    private func searchResults(_ guide: ThesisGuide) -> some View {
        let steps = guide.search(query)
        let cards = store.searchCards(query)
        if steps.isEmpty && cards.isEmpty {
            ContentUnavailableView.search(text: query)
        }
        if !steps.isEmpty {
            Section("Course steps") {
                ForEach(steps, id: \.step.id) { hit in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(hit.step.title).font(.subheadline)
                        Text([hit.step.label ?? hit.step.figure?.label, hit.lesson.title].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .tag(LessonRoute(lessonID: hit.lesson.id, start: hit.index))
                }
            }
        }
        if !cards.isEmpty {
            Section("Cards") {
                ForEach(cards) { card in
                    Button {
                        reader = card
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.title ?? card.prompt.trimmingCharacters(in: .whitespacesAndNewlines))
                                .font(.subheadline)
                                .lineLimit(2)
                            Text(store.decksBySlug[card.deck]?.shortTitle ?? card.deck)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// What the Course tab shows before a lesson is chosen: where the reader is,
/// and the modules as a map of the thesis.
private struct CourseOverview: View {
    let guide: ThesisGuide
    let open: (LessonRoute) -> Void
    @Environment(CourseStore.self) private var course

    private let columns = [GridItem(.adaptive(minimum: 260, maximum: 420), spacing: 14, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let next = course.nextUnread {
                    Button {
                        open(LessonRoute(lessonID: next.lesson.id, start: next.index))
                    } label: {
                        ActionCard(
                            title: course.stepsRead == 0 ? "Start the course" : "Continue: \(next.lesson.title)",
                            subtitle: "Step \(next.index + 1) of \(next.lesson.steps.count) · \(next.lesson.steps[next.index].title)",
                            symbol: "play.fill", tint: Theme.accent)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)
                }
                LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                    ForEach(guide.modules) { module in moduleCard(module) }
                }
            }
            .padding(20)
        }
        .navigationTitle(guide.title)
    }

    private func moduleCard(_ module: GuideModule) -> some View {
        let steps = module.lessons.flatMap(\.steps)
        let done = course.readState.readCount(steps)
        return Button {
            if let lesson = module.lessons.first(where: { course.readState.readCount($0.steps) < $0.steps.count }) ?? module.lessons.first {
                open(LessonRoute(lessonID: lesson.id))
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(module.code)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.accent)
                    Spacer()
                    Text("\(done)/\(steps.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Text(module.title)
                    .font(.headline)
                Text(module.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ProgressView(value: steps.isEmpty ? 0 : Double(done) / Double(steps.count))
                    .tint(Theme.accent)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background.secondary, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

/// One lesson as a pager of steps. Opening a step marks it read. The arrow
/// keys move between steps, so a lesson reads from the keyboard on the Mac.
struct LessonView: View {
    let lesson: GuideLesson
    let module: GuideModule?
    let startIndex: Int
    let openLesson: (GuideLesson) -> Void
    @Environment(GuideReadState.self) private var readState
    @Environment(CourseStore.self) private var course
    @State private var index: Int

    init(lesson: GuideLesson, module: GuideModule?, startIndex: Int = 0, openLesson: @escaping (GuideLesson) -> Void = { _ in }) {
        self.lesson = lesson
        self.module = module
        self.startIndex = startIndex
        self.openLesson = openLesson
        _index = State(initialValue: startIndex)
    }

    private var isLast: Bool { index >= lesson.steps.count - 1 }

    var body: some View {
        TabView(selection: $index) {
            ForEach(Array(lesson.steps.enumerated()), id: \.element.id) { i, step in
                ScrollView {
                    StepView(step: step, lessonTitle: lesson.title)
                        .padding(.horizontal, 22)
                        .padding(.top, 10)
                        .padding(.bottom, 40)
                }
                .tag(i)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { pagerBar }
        .onAppear { mark() }
        .task {
            // A paged TabView can reset to its first page while it lays out, so
            // a start other than the first step is applied again once it is on screen.
            guard startIndex > 0 else { return }
            try? await Task.sleep(for: .milliseconds(350))
            index = startIndex
        }
        .onChange(of: index) { mark() }
    }

    private func mark() {
        guard lesson.steps.indices.contains(index) else { return }
        readState.markRead(lesson.steps[index].id)
    }

    private var pagerBar: some View {
        HStack {
            Button {
                withAnimation { index = max(0, index - 1) }
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(index == 0)
            .keyboardShortcut(.leftArrow, modifiers: [])
            .help("Previous step (←)")
            Spacer()
            VStack(spacing: 2) {
                Text("Step \(index + 1) of \(lesson.steps.count)")
                    .font(.caption.weight(.semibold))
                if let module {
                    Text("\(module.code) · \(lesson.thesis)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if isLast, let next = course.lesson(after: lesson) {
                Button {
                    openLesson(next)
                } label: {
                    Label("Next lesson", systemImage: "arrow.right.circle.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .help("\(next.title) (→)")
            } else {
                Button {
                    withAnimation { index = min(lesson.steps.count - 1, index + 1) }
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(isLast)
                .keyboardShortcut(.rightArrow, modifiers: [])
                .help("Next step (→)")
            }
        }
        .font(.title3)
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(.bar)
    }
}
