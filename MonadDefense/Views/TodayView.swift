import SwiftUI

struct TodayView: View {
    let openLesson: (LessonRoute) -> Void
    @Environment(StudyStore.self) private var store
    @Environment(CourseStore.self) private var course
    @State private var session: StudySession?
    #if DEBUG
        @State private var debugReader: Card?
        @State private var debugFigures: Card?
    #endif

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    TimelineView(.everyMinute) { _ in
                        content(wide: proxy.size.width >= 780, compact: proxy.size.width < 600)
                    }
                        .padding(.horizontal, proxy.size.width < 600 ? 18 : 32)
                        .padding(.vertical, 22)
                        .readingColumn(1120)
                }
            }
            .background(.background.secondary.opacity(0.55))
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $session) { SessionView(session: $0) }
            #if DEBUG
                .sheet(item: $debugReader) { CardReaderView(card: $0) }
                .fullScreenCover(item: $debugFigures) { FigureGalleryView(card: $0) }
                .onAppear {
                    session = session ?? DebugRouter.demoSession(from: store)
                    debugReader =
                        debugReader ?? DebugRouter.demoReaderID.flatMap { store.cardsByID[$0] }
                    debugFigures =
                        debugFigures ?? DebugRouter.demoFiguresID.flatMap { store.cardsByID[$0] }
                }
            #endif
        }
    }

    private func content(wide: Bool, compact: Bool) -> some View {
        let plan = store.reviewPlan
        let reading = ReadingTarget(course.nextUnread)
        let shortFirst = plan.count > 0 && (compact || reading == nil)
        let columns = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 22))
                           : AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
        return VStack(alignment: .leading, spacing: wide ? 24 : 18) {
            HStack(alignment: .firstTextBaseline) {
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.headline)
                Spacer()
                Text("\(store.reviewsToday) reviewed today")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(.primary.opacity(0.74))
            }
            if shortFirst {
                StudyBanner(section: plan.learning ? "Short session" : "Due now",
                            title: plan.title(short: true),
                            detail: plan.learning ? "No reviews due · \(plan.cards.count) unseen"
                                : "\(plan.cards.count) due · Oldest first",
                            actionTitle: plan.learning ? "Start learning" : "Start review") {
                    session = store.reviewSession(short: true)
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            } else if let reading {
                StudyBanner(section: "Thesis course", title: reading.title, detail: reading.detail,
                            actionTitle: course.stepsRead == 0 ? "Start reading" : "Continue reading") {
                    openLesson(reading.route)
                }
                .keyboardShortcut("l", modifiers: .command)
            }
            columns {
                StudyActions(plan: plan, reading: reading, shortFirst: shortFirst, session: $session, openLesson: openLesson)
                CommitteePrompt(session: $session)
            }
            if let module = course.guide?.foundations {
                FoundationShortcut(module: module, openLesson: openLesson)
            }
            StalenessNotice(ageInDays: store.bank.ageInDays)
        }
    }
}

private struct StudyActions: View {
    let plan: ReviewPlan
    let reading: ReadingTarget?
    let shortFirst: Bool
    @Binding var session: StudySession?
    let openLesson: (LessonRoute) -> Void
    @Environment(StudyStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Study sessions").font(.title2.bold()).padding(.bottom, 4)
            if shortFirst, let reading {
                StudyRow(title: "Thesis course", detail: reading.title, symbol: "book") {
                    openLesson(reading.route)
                }
                .keyboardShortcut("l", modifiers: .command)
                Divider()
            }
            if plan.count > 0, !shortFirst || plan.count > plan.shortCount {
                StudyRow(title: plan.title(short: false),
                         detail: plan.learning ? "From \(plan.cards.count) unseen cards" : "All cards due now",
                         symbol: "rectangle.stack", tint: .teal) {
                    session = store.reviewSession()
                }
                .macShortcut(shortFirst ? nil : "r", modifiers: [.command, .shift])
                Divider()
            }
            if !shortFirst, plan.count > plan.shortCount {
                StudyRow(title: "Short session", detail: plan.title(short: true),
                         symbol: "timer", tint: .orange) {
                    session = store.reviewSession(short: true)
                }
                Divider()
            }
            StudyRow(title: "Quick quiz", detail: "Multiple choice and formulas",
                     symbol: "checklist") { session = store.quizSession() }
        }
        .studyPanel()
    }
}

private struct CommitteePrompt: View {
    @Environment(StudyStore.self) private var store
    @Binding var session: StudySession?

    var body: some View {
        if let pick = store.committeePick {
            VStack(alignment: .leading, spacing: 18) {
                Label("Committee rehearsal", systemImage: "person.2")
                    .font(.title2.bold())
                Text(cardMarkdown(pick.prompt))
                    .font(.system(.title2, design: .serif))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text("Answer aloud, then compare your reasoning.")
                    .font(.subheadline).foregroundStyle(.secondary)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { actions(pick) }
                    VStack(alignment: .leading, spacing: 10) { actions(pick) }
                }
                .controlSize(.large)
            }
            .studyPanel()
        }
    }

    @ViewBuilder
    private func actions(_ pick: Card) -> some View {
        Button("Rehearse one") {
            session = StudySession(mode: .committee, title: "Committee rehearsal", cards: [pick], track: pick.track)
        }
        .buttonStyle(.borderedProminent)
        Button("Rehearse \(min(12, store.defenseCards.count))") { session = store.committeeSession() }
            .buttonStyle(.bordered)
    }
}

private struct FoundationShortcut: View {
    let module: GuideModule
    let openLesson: (LessonRoute) -> Void
    @Environment(CourseStore.self) private var course
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let target = ReadingTarget(course.firstUnread(in: module.lessons))
        let layout = sizeClass == .compact ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                                          : AnyLayout(HStackLayout(spacing: 20))
        layout {
            StudyRow(title: "Foundations", detail: target?.detail ?? "Revisit the seven lessons",
                     symbol: "waveform.path.ecg", tint: .indigo) {
                if let target { openLesson(target.route) }
                else if let first = module.lessons.first { openLesson(LessonRoute(lessonID: first.id)) }
            }
            FoundationPracticeButton(module: module)
                .buttonStyle(.bordered).controlSize(.large)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
        .background(.background, in: .rect(cornerRadius: 18))
    }
}
