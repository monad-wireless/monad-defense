import SwiftUI

struct CourseOverview: View {
    let guide: ThesisGuide
    let section: CourseSection
    let open: (LessonRoute) -> Void
    @Environment(CourseStore.self) private var course

    var body: some View {
        let optional = section == .foundations
        let lessons = optional ? guide.foundations?.lessons ?? [] : guide.thesisLessons
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if section == .saved {
                    Text("Saved steps").font(.largeTitle.bold())
                    SavedSteps(guide: guide, open: open)
                } else {
                    if let target = ReadingTarget(course.firstUnread(in: lessons)) {
                        StudyBanner(section: optional ? "Foundations" : "Thesis course", title: target.title,
                                    detail: target.detail,
                                    actionTitle: course.readState.readCount(lessons.flatMap(\.steps)) == 0
                                        ? "Start reading" : "Continue reading") {
                            open(target.route)
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                    Text(optional ? "Choose a lesson" : "Thesis outline")
                        .font(.title2.bold())
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if optional {
                            ForEach(lessons) { lesson in
                                StudyRow(title: lesson.title, detail: lesson.summary, symbol: "book") {
                                    open(LessonRoute(lessonID: lesson.id))
                                }
                                Divider()
                            }
                        } else {
                            ForEach(guide.modules.filter { !$0.isFoundations }) { module in
                                moduleLink(module)
                                Divider()
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
            .padding(26)
            .readingColumn(980)
        }
        .navigationTitle(section.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func moduleLink(_ module: GuideModule) -> some View {
        let done = course.readState.readCount(module.lessons.flatMap(\.steps))
        return Button {
            if let next = ReadingTarget(course.firstUnread(in: module.lessons)) {
                open(next.route)
            } else if let first = module.lessons.first {
                open(LessonRoute(lessonID: first.id))
            }
        } label: {
            HStack(spacing: 16) {
                Text(String(format: "%02d", module.order))
                    .font(.system(.title2, design: .serif, weight: .medium))
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text(module.title).font(.headline)
                    Text(module.subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Text("\(done)/\(module.stepCount)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.vertical, 16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
    }
}

struct SavedSteps: View {
    let guide: ThesisGuide
    let open: (LessonRoute) -> Void
    @Environment(GuideReadState.self) private var state

    var body: some View {
        let saved = guide.lessons.flatMap(\.steps).filter { state.bookmarks.contains($0.id) }
        if saved.isEmpty {
            ContentUnavailableView("No saved steps", systemImage: "bookmark",
                description: Text("Use the bookmark in a lesson to keep a paper, figure or explanation here."))
        } else {
            ForEach(saved) { step in
                if let hit = guide.locate(step: step.id) {
                    StudyRow(title: step.title, detail: hit.lesson.title, symbol: "bookmark.fill") {
                        open(LessonRoute(lessonID: hit.lesson.id, start: hit.index))
                    }
                }
            }
        }
    }
}

struct StepBookmark: View {
    let id: String
    @Environment(GuideReadState.self) private var state

    var body: some View {
        let saved = state.bookmarks.contains(id)
        Button {
            state.toggleBookmark(id)
        } label: {
            Label(saved ? "Remove bookmark" : "Save step", systemImage: saved ? "bookmark.fill" : "bookmark")
        }
        .help(saved ? "Remove bookmark" : "Save step")
        .macShortcut("d", modifiers: .command)
    }
}
