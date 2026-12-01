import SwiftUI

/// The first screen: what to do now. Three kinds of work, in the order a day
/// of preparation takes them: learn the next part of the course, review what
/// is due, rehearse the committee's questions.
struct TodayView: View {
    /// Open a lesson in the Course tab.
    let openLesson: (LessonRoute) -> Void

    @Environment(StudyStore.self) private var store
    @Environment(CourseStore.self) private var course
    @State private var session: StudySession?
    #if DEBUG
        @State private var debugReader: Card?
        @State private var debugFigures: Card?
    #endif

    private let columns = [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: 12, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    StalenessNotice(ageInDays: store.bank.ageInDays)
                    actions
                    committeeSpotlight
                }
                .frame(maxWidth: 1080)
                .frame(maxWidth: .infinity)
                .padding()
            }
            .background(.background.secondary.opacity(0.4))
            .navigationTitle("Today")
            .fullScreenCover(item: $session) { session in
                SessionView(session: session)
            }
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

    /// Two rings and four metrics in one row where they fit (iPad, Mac). On a
    /// phone the row does not fit, and SwiftUI then squeezed the metric labels
    /// until they wrapped one letter per line (seen 2026-12-01 on an iPhone 18
    /// Pro simulator); there the metrics go under the rings instead.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 24) {
                rings
                metrics
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 24) {
                    rings
                    Spacer(minLength: 0)
                }
                metrics
            }
        }
        .padding(18)
        .background(.background, in: .rect(cornerRadius: 20))
    }

    @ViewBuilder
    private var rings: some View {
        ring(value: course.progress, label: "course", tint: Theme.accent)
        ring(value: store.overallStats.mastery, label: "cards", tint: .teal)
    }

    private var metrics: some View {
        let due = store.dueCards.count
        return VStack(alignment: .leading, spacing: 8) {
            metric(
                value: "\(course.stepsRead)/\(course.guide?.stepCount ?? 0)", label: "course steps read",
                symbol: "book.pages", tint: Theme.accent)
            metric(
                value: "\(due)", label: due == 1 ? "card due" : "cards due",
                symbol: "tray.full", tint: due > 0 ? .orange : .green)
            metric(
                value: "\(store.streak)", label: "day streak", symbol: "flame",
                tint: store.streak > 0 ? .red : .secondary)
            metric(
                value: "\(store.reviewsToday)", label: "reviews today",
                symbol: "checkmark.circle", tint: .teal)
        }
    }

    private func ring(value: Double, label: String, tint: Color) -> some View {
        ZStack {
            ProgressRing(progress: value, tint: tint, lineWidth: 9)
            VStack(spacing: 0) {
                Text("\(Int((value * 100).rounded()))")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 92, height: 92)
    }

    private func metric(value: String, label: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .frame(width: 22)
            Text(value)
                .font(.system(.body, design: .rounded, weight: .semibold))
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        // A label that does not fit must make ViewThatFits pick the stacked
        // layout, not wrap inside the row.
        .fixedSize()
    }

    private var actions: some View {
        let due = store.dueCards.count
        return LazyVGrid(columns: columns, spacing: 12) {
            if let next = course.nextUnread {
                Button {
                    openLesson(LessonRoute(lessonID: next.lesson.id, start: next.index))
                } label: {
                    ActionCard(
                        title: course.stepsRead == 0 ? "Start the course" : "Continue the course",
                        subtitle: "\(next.lesson.title) · step \(next.index + 1) of \(next.lesson.steps.count)",
                        symbol: "book.pages", tint: Theme.accent)
                }
                .keyboardShortcut("l", modifiers: .command)
            }
            Button {
                session = store.reviewSession()
            } label: {
                ActionCard(
                    title: due > 0 ? "Review \(due) due" : "Learn new cards",
                    subtitle: due > 0
                        ? "Spaced repetition: clear the queue"
                        : "Nothing is due. Take ten new cards",
                    symbol: "rectangle.on.rectangle.angled", tint: .orange)
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])
            Button {
                session = store.quizSession()
            } label: {
                ActionCard(
                    title: "Quick quiz", subtitle: "Ten questions and formulas, weak ones first",
                    symbol: "checklist", tint: .teal)
            }
            Button {
                session = store.committeeSession()
            } label: {
                ActionCard(
                    title: "Committee room",
                    subtitle: "Examiner questions. Answer aloud, then turn the card",
                    symbol: "person.3.fill", tint: .red)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var committeeSpotlight: some View {
        if let pick = store.committeePick {
            VStack(alignment: .leading, spacing: 10) {
                Label("A question to answer now", systemImage: "scope")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(pick.prompt.trimmingCharacters(in: .whitespacesAndNewlines))
                    .font(.body)
                    .fontDesign(.serif)
                    .lineLimit(4)
                HStack {
                    DifficultyBadge(difficulty: pick.difficulty, defense: pick.defense)
                    Spacer()
                    Button("Answer it") {
                        session = StudySession(mode: .committee, title: "Committee room", cards: [pick], track: pick.track)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: .rect(cornerRadius: 20))
        }
    }
}
