import SwiftUI

// MARK: - Unified study session (flash / mcq / formula)
//
// Keys on a Mac: space shows the answer, 1–4 grade it (Again, Hard, Good,
// Easy), 1–n pick an MCQ option by its shown position (the order is shuffled,
// so each option carries its number), return moves on, esc closes.

struct SessionView: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    private var largeType: Bool { typeSize >= .xxLarge }

    let session: StudySession

    @State private var index = 0
    @State private var tally = SessionTally()
    @State private var revealed = false
    @State private var selectedChoice: Int?
    @State private var choiceOrder: [Int] = []
    @State private var feedback: FeedbackKind?
    @State private var saved = false
    @State private var readingTarget: Card?

    enum FeedbackKind { case success, warning, error }

    private var card: Card? {
        index < session.cards.count ? session.cards[index] : nil
    }

    var body: some View {
        NavigationStack {
            Group {
                if session.cards.isEmpty {
                    ContentUnavailableView(
                        "Nothing here yet", systemImage: "checkmark.seal",
                        description: Text("You have no cards waiting for review."))
                } else if let card {
                    cardStage(card)
                } else {
                    summary
                }
            }
            .navigationTitle(session.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", systemImage: "xmark") { finish() }
                        .keyboardShortcut(.cancelAction)
                        .disabled(readingTarget != nil)
                }
                if card != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Text("\(index + 1)/\(session.cards.count)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .sheet(item: $readingTarget) { card in
                CardReaderView(card: card)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if card != nil {
                    ProgressView(value: Double(index), total: Double(session.cards.count))
                        .tint(Theme.accent)
                        .padding(.horizontal)
                }
            }
        }
        .interactiveDismissDisabled()
        .sensoryFeedback(trigger: feedback) { _, new in
            switch new {
            case .success: .success
            case .warning: .warning
            case .error: .error
            case nil: nil
            }
        }
        .onAppear { prepare() }
    }

    // MARK: Stage

    @ViewBuilder
    private func cardStage(_ card: Card) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label(store.decksBySlug[card.deck]?.shortTitle ?? card.track.displayName, systemImage: card.kind.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(card.track.tint)
                    Spacer()
                    Text(card.kind.displayName)
                        .font(.caption).foregroundStyle(.secondary)
                }

                switch card.kind {
                case .flash: flashBody(card)
                case .mcq: mcqBody(card)
                case .formula: formulaBody(card)
                }

                if revealed {
                    revealFooter(card)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding()
            .readingColumn()
            .animation(.spring(duration: 0.35), value: revealed)
        }
        .id(card.id)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            bottomBar(card)
                .readingColumn()
                .padding()
                .background(.bar)
        }
    }

    // MARK: Flash

    @ViewBuilder
    private func flashBody(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(cardMarkdown(card.prompt))
                .cardProse()
            if revealed {
                Divider()
                Text("Answer").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Text(cardMarkdown(card.back ?? ""))
                    .font(.body)
                    .fontDesign(.serif)
                    .lineSpacing(3)
                if let why = card.why {
                    Label {
                        Text(cardMarkdown(why))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } icon: {
                        Image(systemName: "lightbulb")
                            .foregroundStyle(.yellow)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .onTapGesture {
            if !revealed { reveal() }
        }
    }

    // MARK: MCQ

    @ViewBuilder
    private func mcqBody(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(cardMarkdown(card.prompt))
                .cardProse()
            VStack(spacing: 10) {
                ForEach(Array(choiceOrder.enumerated()), id: \.element) { position, original in
                    choiceButton(card, original: original, position: position)
                }
            }
        }
    }

    private func choiceButton(_ card: Card, original: Int, position: Int) -> some View {
        let text = card.choices?[original] ?? ""
        let isCorrect = original == card.correct
        let isSelected = selectedChoice == original
        let number = position + 1

        return Button {
            guard !revealed else { return }
            selectedChoice = original
            let ok = isCorrect
            feedback = ok ? .success : .error
            record(ok ? .good : .again, card)
            reveal()
        } label: {
            HStack {
                if Platform.isMac, number <= 9 {
                    KeyCap("\(number)")
                        .foregroundStyle(.secondary)
                }
                Text(cardMarkdown(text))
                    .font(.callout)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if revealed {
                    Image(
                        systemName: isCorrect
                            ? "checkmark.circle.fill"
                            : (isSelected ? "xmark.circle.fill" : "circle"))
                    .foregroundStyle(isCorrect ? .green : (isSelected ? .red : .secondary))
                }
            }
            .padding(14)
            .background(
                revealed && isCorrect
                    ? Color.green.opacity(0.12)
                    : (revealed && isSelected ? Color.red.opacity(0.12) : Color(.tertiarySystemFill)),
                in: .rect(cornerRadius: 14)
            )
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .macShortcut(number <= 9 ? KeyEquivalent(Character("\(number)")) : nil)
        .disabled(revealed || readingTarget != nil)
    }

    // MARK: Formula

    @ViewBuilder
    private func formulaBody(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(cardMarkdown(card.prompt))
                .cardProse()
            if revealed {
                if let latex = card.latex {
                    FormulaBlock(latex: latex)
                }
                if let reading = card.reading {
                    Label {
                        Text(cardMarkdown(reading))
                            .font(.callout)
                            .fontDesign(.serif)
                            .lineSpacing(3)
                    } icon: {
                        Image(systemName: "text.quote")
                            .foregroundStyle(.secondary)
                    }
                }
                if let fields = card.fields, !fields.isEmpty {
                    FormulaFieldsTable(fields: fields)
                }
            }
        }
        .onTapGesture {
            if !revealed { reveal() }
        }
    }

    // MARK: Reveal footer + bottom bar

    @ViewBuilder
    private func revealFooter(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if card.kind != .flash, let explanation = card.explanation {
                Text(cardMarkdown(explanation))
                    .font(.callout)
                    .fontDesign(.serif)
                    .lineSpacing(3)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background.secondary, in: .rect(cornerRadius: 14))
            }
            if let example = card.example, !example.isEmpty {
                ExampleBlock(text: example, tint: card.track.tint)
            }
            FigureStack(figures: card.figures, tint: card.track.tint)
            RelatedCardsRow(card: card, reading: $readingTarget)
            StudySources(card: card)
        }
    }

    @ViewBuilder
    private func bottomBar(_ card: Card) -> some View {
        switch card.kind {
        case .flash:
            if revealed {
                gradeBar(card)
            } else {
                Button {
                    reveal()
                } label: {
                    revealLabel("Show answer", systemImage: "eye")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Theme.accent)
                .macShortcut(.space)
                .disabled(readingTarget != nil)
            }
        case .mcq:
            if revealed { nextButton }
        case .formula:
            if revealed {
                gradeBar(card)
            } else {
                Button {
                    reveal()
                } label: {
                    revealLabel("Show formula", systemImage: "function")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Theme.accent)
                .macShortcut(.space)
                .disabled(readingTarget != nil)
            }
        }
    }

    private func revealLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 8) {
            Label(title, systemImage: systemImage)
            if Platform.isMac { KeyCap("space").opacity(0.8) }
        }
        .frame(maxWidth: .infinity)
    }

    private func gradeBar(_ card: Card) -> some View {
        let snapshot = store.progress(for: card.id).snapshot
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: largeType ? 2 : 4)
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(FSRSRating.allCases, id: \.rawValue) { rating in
                Button {
                    feedback = rating == .again ? .error : .success
                    record(rating, card)
                    advance()
                } label: {
                    VStack(spacing: 2) {
                        HStack(spacing: 5) {
                            if Platform.isMac { KeyCap("\(rating.rawValue)") }
                            Text(rating.label)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        Text(FSRS.intervalPreview(snapshot, rating: rating))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.primary.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .frame(minHeight: 48)
                }
                .buttonStyle(.plain)
                .background(gradeTint(rating).opacity(0.15), in: .rect(cornerRadius: 13))
                .overlay(alignment: .bottom) {
                    Capsule().fill(gradeTint(rating)).frame(width: 26, height: 3)
                }
                .accessibilityLabel("\(rating.label), next review in \(FSRS.intervalPreview(snapshot, rating: rating))")
                .macShortcut(KeyEquivalent(Character("\(rating.rawValue)")))
                .disabled(readingTarget != nil)
            }
        }
    }

    private func gradeTint(_ rating: FSRSRating) -> Color {
        switch rating {
        case .again: .red
        case .hard: .orange
        case .good: .green
        case .easy: .blue
        }
    }

    private var nextButton: some View {
        Button {
            advance()
        } label: {
            Label(
                index + 1 < session.cards.count ? "Next" : "Finish",
                systemImage: "arrow.right")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(Theme.accent)
        .keyboardShortcut(.defaultAction)
        .disabled(readingTarget != nil)
    }

    // MARK: Summary

    private var summary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Label("Session complete", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(.teal)
                Text("\(tally.correct) of \(tally.answered) recalled")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                if !tally.missed.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Worth another look").font(.title2.bold())
                        Text("Open an answer without changing its next review.")
                            .foregroundStyle(.secondary)
                        ForEach(tally.missed) { card in
                            StudyRow(title: card.shortLabel, detail: store.decksBySlug[card.deck]?.shortTitle ?? "",
                                     symbol: card.kind.symbol) { readingTarget = card }
                        }
                    }
                    .studyPanel()
                } else {
                    Text("Your next reviews are scheduled.").foregroundStyle(.secondary)
                }
                Button("Done") { finish() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(24)
            .readingColumn()
        }
        .onAppear { feedback = .success }
    }

    // MARK: Flow

    private func prepare() {
        guard let card else { return }
        choiceOrder = Array((card.choices ?? []).indices).shuffled()
        revealed = false
        selectedChoice = nil
        #if DEBUG
            revealed = DebugRouter.revealsImmediately
        #endif
    }

    private func reveal() { revealed = true }

    private func record(_ rating: FSRSRating, _ card: Card) {
        tally.record(card, rating: rating)
        store.record(rating: rating, for: card)
    }

    private func advance() {
        index += 1
        if index >= session.cards.count { saveResult() }
        prepare()
    }

    private func saveResult() {
        guard !saved else { return }
        store.finishSession(session, tally: tally)
        saved = true
    }

    private func finish() {
        saveResult()
        dismiss()
    }
}
