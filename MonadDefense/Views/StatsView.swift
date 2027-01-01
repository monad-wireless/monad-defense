import Charts
import SwiftUI

struct StatsView: View {
    @Environment(StudyStore.self) private var store
    @Environment(CourseStore.self) private var course
    @State private var session: StudySession?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    overview
                    activity
                    DeckProgress(session: $session)
                    recentSessions
                    DisclosureGroup("Study material") {
                        VStack(alignment: .leading, spacing: 6) {
                            if let guide = course.guide { Text("Thesis revision \(guide.thesisRevision)") }
                            Text("Card bank \(store.bank.bankVersion)")
                            Text("Compiled \(store.bank.generatedAt)")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                }
                .padding(22)
                .readingColumn(960)
            }
            .background(.background.secondary.opacity(0.55))
            .navigationTitle("Progress")
            .fullScreenCover(item: $session) { SessionView(session: $0) }
        }
    }

    private var overview: some View {
        let stats = store.overallStats
        return VStack(alignment: .leading, spacing: 18) {
            Text("Study progress").font(.system(.title, design: .serif, weight: .semibold))
            if let guide = course.guide {
                meter("Thesis steps read", done: course.stepsRead, total: guide.stepCount, tint: Theme.accent)
                if let module = guide.foundations {
                    meter("Foundations read", done: course.readState.readCount(module.lessons.flatMap(\.steps)),
                          total: module.stepCount, tint: .indigo)
                }
            }
            meter("Cards seen", done: stats.seen, total: stats.total, tint: .teal)
        }
        .studyPanel()
    }

    private func meter(_ title: String, done: Int, total: Int, tint: Color) -> some View {
        ProgressView(value: Double(done), total: Double(max(1, total))) {
            HStack {
                Text(title)
                Spacer()
                Text("\(done) / \(total)").monospacedDigit().foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
        .tint(tint)
    }

    private var activity: some View {
        let days = store.activity(days: 42)
        let total = days.reduce(0) { $0 + $1.count }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Reviews over six weeks").font(.title2.bold())
            if total > 0 {
                Text("\(total) reviews · \(store.reviewsToday) today · \(store.streak) day streak")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                Chart(days) { day in
                    BarMark(x: .value("Day", day.id, unit: .day), y: .value("Reviews", day.count))
                        .foregroundStyle(Theme.accent.gradient).cornerRadius(2)
                }
                .frame(height: 130)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .weekOfYear)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
            } else {
                Text("No graded reviews in this period. Reading and Foundations practice don’t add reviews.")
                    .foregroundStyle(.secondary)
            }
        }
        .studyPanel()
    }

    @ViewBuilder
    private var recentSessions: some View {
        let sessions = store.recentSessions
        if !sessions.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Recent sessions").font(.title2.bold())
                ForEach(sessions.prefix(8)) { result in
                    HStack {
                        Text(result.modeRaw)
                        Spacer()
                        Text("\(result.correct)/\(result.total) recalled").monospacedDigit()
                        Text(result.date, format: .dateTime.day().month(.abbreviated)).foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                }
            }
            .studyPanel()
        }
    }
}

private struct DeckProgress: View {
    @Environment(StudyStore.self) private var store
    @Binding var session: StudySession?

    var body: some View {
        let due = store.dueCards
        VStack(alignment: .leading, spacing: 14) {
            Text("Recall by deck").font(.title2.bold())
            Text("Estimated recall applies to cards you’ve already seen. Review due cards directly from each deck.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(Track.allCases.flatMap { store.decks(in: $0) }) { deck in
                let stats = store.stats(over: store.cards(inDeck: deck.slug))
                let cards = due.filter { $0.deck == deck.slug }
                Divider()
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(deck.shortTitle).font(.headline)
                        if stats.seen > 0 {
                            let recall = stats.mastery * Double(stats.total) / Double(stats.seen)
                            Text("\(recall, format: .percent.precision(.fractionLength(0))) estimated recall · \(stats.seen) seen")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                        } else {
                            Text("\(stats.total) unseen").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if !cards.isEmpty {
                        Button("Review \(cards.count) due") {
                            session = StudySession(mode: .review, title: deck.shortTitle, cards: cards, track: deck.track)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        }
        .studyPanel()
    }
}
