import SwiftUI

enum CourseSection: String, CaseIterable {
    case thesis = "Thesis"
    case foundations = "Foundations"
    case saved = "Saved"
}

/// The outline and reader share one route. On a phone an external link must
/// also push the detail column, even when the previous lesson is still open.
struct GuideView: View {
    @Environment(CourseStore.self) private var course
    @Environment(StudyStore.self) private var store
    @State private var selection: LessonRoute?
    @State private var column = NavigationSplitViewColumn.sidebar
    @State private var section = CourseSection.thesis
    @State private var query = ""
    @State private var session: StudySession?
    @State private var reader: Card?
    @State private var expanded = Set<String>()

    var body: some View {
        NavigationSplitView(preferredCompactColumn: $column) {
            Group {
                if let guide = course.guide {
                    sidebar(guide)
                } else {
                    ContentUnavailableView("Course unavailable", systemImage: "book.closed")
                }
            }
            .navigationTitle("Course")
            .navigationSplitViewColumnWidth(min: 290, ideal: 335, max: 440)
        } detail: {
            if let route = selection, let lesson = course.lesson(route.lessonID) {
                LessonView(lesson: lesson, module: course.guide?.module(of: lesson), startIndex: route.start) { next in
                    open(LessonRoute(lessonID: next.id))
                }
                .id(route)
            } else if let guide = course.guide {
                CourseOverview(guide: guide, section: section, open: open)
            }
        }
        .environment(course.readState)
        .fullScreenCover(item: $session) { SessionView(session: $0) }
        .sheet(item: $reader) { CardReaderView(card: $0) }
        .onAppear(perform: openRequested)
        .onChange(of: course.request) { openRequested() }
    }

    private func open(_ route: LessonRoute) {
        selection = route
        column = .detail
        if let lesson = course.lesson(route.lessonID), let module = course.guide?.module(of: lesson) {
            if section != .saved { section = module.isFoundations ? .foundations : .thesis }
            expanded.insert(module.id)
        }
    }

    private func openRequested() {
        if let request = course.request {
            query = ""
            section = .thesis
            open(request)
            course.request = nil
            return
        }
        #if DEBUG
        if selection == nil, let id = DebugRouter.demoGuideStepID, let hit = course.guide?.locate(step: id) {
            open(LessonRoute(lessonID: hit.lesson.id, start: hit.index))
        } else if DebugRouter.demoPractice != nil {
            section = .foundations
        }
        #endif
    }

    private func sidebar(_ guide: ThesisGuide) -> some View {
        List {
            if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                CourseSearch(guide: guide, query: query, reader: $reader, open: open)
            } else {
                Picker("Course section", selection: Binding(get: { section }, set: { value in
                    section = value
                    selection = nil
                    column = .sidebar
                })) {
                    ForEach(CourseSection.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                switch section {
                case .thesis:
                    readingProgress(guide.thesisLessons)
                    ForEach(guide.modules.filter { !$0.isFoundations }) { module in
                        chapter(module)
                    }
                case .foundations:
                    if let module = guide.foundations {
                        readingProgress(module.lessons)
                        FoundationPracticeButton(module: module).buttonStyle(.borderless)
                        lessons(module)
                    }
                case .saved:
                    SavedSteps(guide: guide, open: open)
                }
            }
        }
        .searchable(text: $query, placement: Platform.isMac ? .sidebar : .navigationBarDrawer(displayMode: .always),
                    prompt: "Search lessons and cards")
    }

    private func readingProgress(_ lessons: [GuideLesson]) -> some View {
        let steps = lessons.flatMap(\.steps)
        let count = course.readState.readCount(steps)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(count) of \(steps.count) steps read").font(.subheadline.monospacedDigit())
                Spacer()
                if selection != nil {
                    Button("Overview") { selection = nil }.buttonStyle(.borderless)
                }
            }
            ProgressView(value: Double(count), total: Double(max(1, steps.count)))
            if let target = ReadingTarget(course.firstUnread(in: lessons)) {
                Button { open(target.route) } label: {
                    Label(count == 0 ? "Start reading" : "Continue reading", systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 6)
    }

    private func chapter(_ module: GuideModule) -> some View {
        DisclosureGroup(isExpanded: Binding(get: { expanded.contains(module.id) }, set: { isOpen in
            if isOpen { expanded.insert(module.id) } else { expanded.remove(module.id) }
        })) {
            lessons(module)
            if !store.cards(forModule: module.id).isEmpty {
                Button {
                    session = store.moduleSession(module.id, title: module.title)
                } label: {
                    Label("Review chapter cards", systemImage: "rectangle.stack")
                        .font(.subheadline)
                }
                .buttonStyle(.borderless)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(module.title).font(.headline)
                Text("\(module.lessons.count) lessons · \(module.stepCount) steps")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 5)
        }
    }

    private func lessons(_ module: GuideModule) -> some View {
        ForEach(module.lessons) { lesson in
            let count = course.readState.readCount(lesson.steps)
            Button {
                open(LessonRoute(lessonID: lesson.id))
            } label: {
                HStack(spacing: 8) {
                    Text(lesson.title).multilineTextAlignment(.leading).foregroundStyle(.primary)
                    Spacer(minLength: 0)
                    if count == lesson.steps.count {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.teal)
                    } else {
                        Text("\(count)/\(lesson.steps.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8).padding(.horizontal, 6)
                .frame(minHeight: Platform.isMac ? 34 : 44)
                .background(Theme.accent.opacity(selection?.lessonID == lesson.id ? 0.18 : 0), in: .rect(cornerRadius: 8))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct CourseSearch: View {
    let guide: ThesisGuide
    let query: String
    @Binding var reader: Card?
    let open: (LessonRoute) -> Void
    @Environment(StudyStore.self) private var store

    var body: some View {
        let steps = guide.search(query)
        let cards = store.searchCards(query)
        if steps.isEmpty && cards.isEmpty { ContentUnavailableView.search(text: query) }
        if !steps.isEmpty {
            Section("Course steps") {
                ForEach(steps, id: \.step.id) { hit in
                    Button { open(LessonRoute(lessonID: hit.lesson.id, start: hit.index)) } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(hit.step.title)
                            Text([hit.step.label ?? hit.step.figure?.label, hit.lesson.title].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        if !cards.isEmpty {
            Section("Card previews") {
                ForEach(cards) { card in
                    Button(card.shortLabel) { reader = card }
                        .buttonStyle(.plain)
                }
            }
        }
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
    @Environment(\.horizontalSizeClass) private var width
    @State private var index: Int

    init(lesson: GuideLesson, module: GuideModule?, startIndex: Int = 0, openLesson: @escaping (GuideLesson) -> Void = { _ in }) {
        self.lesson = lesson
        self.module = module
        self.startIndex = startIndex
        self.openLesson = openLesson
        _index = State(initialValue: startIndex)
    }

    var body: some View {
        TabView(selection: $index) {
            ForEach(Array(lesson.steps.enumerated()), id: \.element.id) { i, step in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if width == .compact {
                            Text(lesson.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        StepView(step: step, lessonTitle: lesson.title)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, width == .compact ? 12 : 22)
                    .padding(.bottom, 40)
                }
                .tag(i)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .navigationTitle(width == .compact ? (module?.isFoundations == true ? "Foundations" : "Thesis") : lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(width == .compact ? .hidden : .automatic, for: .tabBar)
        .toolbar {
            if lesson.steps.indices.contains(index) { StepBookmark(id: lesson.steps[index].id) }
            if lesson.steps.count > 1 { StepMenu(lesson: lesson, index: $index) }
            if let module, module.isFoundations, !lesson.practiceItems.isEmpty {
                FoundationPracticeButton(module: module, lesson: lesson)
                    .help("Practise this lesson")
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                ProgressView(value: Double(index + 1), total: Double(max(1, lesson.steps.count)))
                    .accessibilityHidden(true)
                LessonPager(lesson: lesson, module: module, index: $index, openLesson: openLesson)
            }
        }
        .onAppear { mark() }
        .task {
            // A paged TabView can reset to its first page while it lays out, so
            // a start other than the first step is applied again once it is on screen.
            guard startIndex > 0 else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, index == 0 else { return }
            index = startIndex
        }
        .onChange(of: index) { mark() }
    }

    private func mark() {
        guard lesson.steps.indices.contains(index) else { return }
        readState.markRead(lesson.steps[index].id)
    }
}

private struct LessonPager: View {
    let lesson: GuideLesson
    let module: GuideModule?
    @Binding var index: Int
    let openLesson: (GuideLesson) -> Void
    @Environment(CourseStore.self) private var course

    private var isLast: Bool { index >= lesson.steps.count - 1 }

    var body: some View {
        HStack {
            Button {
                withAnimation { index = max(0, index - 1) }
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(index == 0)
            .keyboardShortcut(.leftArrow, modifiers: [])
            .accessibilityLabel("Previous step")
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
            } else if isLast, let module, module.isFoundations {
                FoundationPracticeButton(module: module)
                    .labelStyle(.iconOnly)
            } else {
                Button {
                    withAnimation { index = min(lesson.steps.count - 1, index + 1) }
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(isLast)
                .keyboardShortcut(.rightArrow, modifiers: [])
                .accessibilityLabel("Next step")
                .help("Next step (→)")
            }
        }
        .font(.title3)
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct StepMenu: View {
    let lesson: GuideLesson
    @Binding var index: Int

    var body: some View {
        Menu {
            Picker("Go to step", selection: $index) {
                ForEach(Array(lesson.steps.enumerated()), id: \.element.id) { i, step in
                    Text("\(i + 1). \(step.title)").tag(i)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label("Go to step", systemImage: "list.bullet")
        }
        .help("Go to a step in this lesson")
    }
}
