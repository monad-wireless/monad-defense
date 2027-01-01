import SwiftUI

struct FoundationPracticeButton: View {
    let module: GuideModule
    var lesson: GuideLesson?
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Label(lesson == nil ? "Practise foundations" : "Practise", systemImage: "questionmark.bubble")
        }
        .sheet(isPresented: $showing) {
            FoundationPractice(module: module, start: lesson)
        }
        #if DEBUG
        .onAppear {
            if lesson == nil, DebugRouter.demoPractice != nil { showing = true }
        }
        #endif
    }
}

private struct FoundationPractice: View {
    private struct Topic: Hashable {
        let title: String
        let items: [PracticeItem]

        init(_ lesson: GuideLesson) {
            title = lesson.title
            items = lesson.practiceItems
        }

        init(mixing topics: [Topic]) {
            title = "Mixed round"
            items = topics.compactMap { $0.items.randomElement() }.shuffled()
        }
    }

    private let topics: [Topic]
    @Environment(\.dismiss) private var dismiss
    @State private var path: [Topic]

    init(module: GuideModule, start: GuideLesson? = nil) {
        topics = module.lessons.map(Topic.init).filter { !$0.items.isEmpty }
        var first = start
        #if DEBUG
        if let id = DebugRouter.demoPractice {
            first = module.lessons.first { $0.id == id }
        }
        #endif
        _path = State(initialValue: first.map { [Topic($0)] } ?? [])
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    Button {
                        path.append(Topic(mixing: topics))
                    } label: {
                        Label("One question from each lesson", systemImage: "shuffle")
                    }
                    .disabled(topics.isEmpty)
                } footer: {
                    Text("Answer aloud, then check your explanation. You can retry questions before you leave. Daily reviews stay unchanged.")
                }
                Section("Choose a lesson") {
                    ForEach(topics, id: \.self) { topic in
                        NavigationLink(value: topic) {
                            LabeledContent(topic.title, value: "\(topic.items.count)")
                        }
                    }
                }
            }
            .navigationTitle("Practise foundations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { closeButton }
            .navigationDestination(for: Topic.self) { topic in
                PracticeView(items: topic.items)
                    .navigationTitle(topic.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { closeButton }
            }
        }
        #if targetEnvironment(macCatalyst)
        .frame(minWidth: 560, minHeight: 610)
        #endif
        .tint(Theme.accent)
    }

    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
        }
    }
}

private struct PracticeView: View {
    @Environment(\.dismiss) private var back
    @State private var round: PracticeRound

    init(items: [PracticeItem]) {
        var initial = PracticeRound(items: items)
        #if DEBUG
        if DebugRouter.revealsImmediately { initial.reveal() }
        #endif
        _round = State(initialValue: initial)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let item = round.current {
                    Text("Question \(round.index + 1) of \(round.items.count)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    ProgressView(value: Double(round.index + 1), total: Double(round.items.count))
                    InlineMathText(item.check.question, font: .title2)
                        .fontWeight(.semibold)
                        .accessibilityAddTraits(.isHeader)
                    if round.revealed {
                        explanation(item)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 12) { responses }
                            VStack(alignment: .leading, spacing: 12) { responses }
                        }
                    } else {
                        Button("Show answer") { round.reveal() }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                    }
                } else {
                    summary
                }
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .id(round.current?.step.id)
    }

    @ViewBuilder
    private var responses: some View {
        Button("Flag for retry") { round.advance(retry: true) }
            .buttonStyle(.bordered)
        Button("I could explain it") { round.advance(retry: false) }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
    }

    private func explanation(_ item: PracticeItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sample answer").font(.headline).foregroundStyle(Theme.accent)
            InlineMathText(item.check.answer)
            NavigationLink {
                ScrollView {
                    StepView(step: item.step, lessonTitle: item.lessonTitle)
                        .padding(20)
                }
                .navigationTitle(item.lessonTitle)
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                Label("Review this step", systemImage: "book")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.accent.opacity(0.07), in: .rect(cornerRadius: 16))
    }

    @ViewBuilder
    private var summary: some View {
        Label("Round complete", systemImage: "checkmark.circle")
            .font(.title2.weight(.semibold))
        Text("You marked \(round.items.count - round.flagged.count) of \(round.items.count) as understood.")
        if !round.flagged.isEmpty {
            Button("Retry flagged questions (\(round.flagged.count))") {
                round.retryFlagged()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        Button("Choose another lesson") { back() }
            .buttonStyle(.bordered)
    }
}
