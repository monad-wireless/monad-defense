import SwiftUI

/// One course step, in the order a reader needs it: what it is, the figure
/// with what to look at, the words, the formula and how it is built, each
/// symbol, the diagrams and plots, the widget to try, what follows from it,
/// and questions whose answers stay hidden until asked for.
///
/// In a wide window (the Mac, an iPad) a step with a thesis figure puts the
/// picture on the left and keeps it in view while the text scrolls beside it.
struct StepView: View {
    let step: GuideStep
    let lessonTitle: String
    @State private var answerShown = false
    @State private var zoomed = false
    @State private var walkIndex = 0
    @State private var buildIndex = 0
    @State private var quizChoice: Int?

    var body: some View {
        #if DEBUG
        if DebugRouter.widgetOnly, let widget = step.widget {
            GuideWidgetView(ref: widget)
        } else {
            layout
        }
        #else
        layout
        #endif
    }

    @ViewBuilder
    private var layout: some View {
        if let figure = step.figure {
            // Side by side only where both columns have room: a wide Mac
            // window, not an iPad in portrait with the sidebar open.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 28) {
                    VStack(alignment: .leading, spacing: 18) {
                        header
                        figureBlock(figure)
                    }
                    .frame(minWidth: 520, maxWidth: .infinity, alignment: .topLeading)
                    VStack(alignment: .leading, spacing: 18) { rest }
                        .frame(minWidth: 360, maxWidth: 520, alignment: .topLeading)
                }
                singleColumn
            }
            .fullScreenCover(isPresented: $zoomed) { FigureZoom(figure: figure) }
        } else {
            singleColumn
        }
    }

    private var singleColumn: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            if let figure = step.figure { figureBlock(figure) }
            rest
        }
        .frame(maxWidth: 780, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    /// Everything after the header and the thesis figure.
    @ViewBuilder
    private var rest: some View {
        if !step.body.isEmpty {
            GuideMarkdown(source: step.body)
                .fontDesign(.serif)
        }
        if let latex = step.latex {
            formulaBlock(latex)
        }
        if !step.symbols.isEmpty {
            section("Symbol by symbol", symbol: "character.textbox") { symbolTable }
        }
        if let figures = step.figures, !figures.isEmpty {
            FigureStack(figures: figures)
        }
        if let widget = step.widget {
            section("Try it", symbol: "slider.horizontal.3") { GuideWidgetView(ref: widget) }
        }
        if !step.implies.isEmpty {
            section("What it implies", symbol: "arrow.turn.down.right") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(step.implies, id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("•").foregroundStyle(Theme.accent)
                            InlineMathText(line)
                        }
                    }
                }
            }
        }
        if let quiz = step.quiz { quizCard(quiz) }
        if let check = step.check { checkCard(check) }
        if !step.anchors.isEmpty {
            SourceChips(anchors: step.anchors, sources: [])
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Label(kindName, systemImage: kindSymbol)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Theme.accent.opacity(0.14), in: .capsule)
                    .foregroundStyle(Theme.accent)
                if let label = step.label ?? step.figure?.label {
                    Text(label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                if let url = ThesisLinks.reader(for: step) {
                    // The default browser keeps the reader's login; an in-app
                    // Safari view would not share its cookie.
                    Link(destination: url) {
                        Label("In the thesis", systemImage: "arrow.up.right.square")
                            .font(.caption2.weight(.semibold))
                    }
                    .help("Open this place in the thesis reader")
                }
            }
            Text(step.title)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var kindName: String {
        switch step.kind {
        case .idea: "Idea"
        case .equation: "Equation"
        case .figure: "Figure"
        }
    }

    private var kindSymbol: String {
        switch step.kind {
        case .idea: "lightbulb"
        case .equation: "function"
        case .figure: "photo"
        }
    }

    // MARK: Thesis figure with a guided walk

    private func figureBlock(_ figure: GuideFigureRef) -> some View {
        let walk = figure.walk ?? []
        let point = walk.indices.contains(walkIndex) ? walk[walkIndex] : nil
        return VStack(alignment: .leading, spacing: 10) {
            if let image = UIImage(named: figure.asset) {
                Button {
                    zoomed = true
                } label: {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .overlay {
                            GeometryReader { proxy in
                                if let rect = point?.rect { spotlight(rect, in: proxy.size) }
                            }
                        }
                        .padding(8)
                        .background(Color.white, in: .rect(cornerRadius: 12))
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.caption)
                                .padding(6)
                                .background(.thinMaterial, in: .circle)
                                .padding(6)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Enlarge \(figure.label ?? "figure")")
            } else {
                Label("Figure \(figure.asset) is not in the bundle", systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if !walk.isEmpty, let point {
                walkPanel(walk, point)
            }
            InlineMathText((figure.label.map { "**\($0).** " } ?? "") + figure.caption, font: .footnote)
                .foregroundStyle(.secondary)
        }
    }

    /// Dim the picture outside the region the current point is about.
    private func spotlight(_ unit: CGRect, in size: CGSize) -> some View {
        let rect = CGRect(
            x: unit.minX * size.width, y: unit.minY * size.height,
            width: unit.width * size.width, height: unit.height * size.height)
        return ZStack {
            Path { path in
                path.addRect(CGRect(origin: .zero, size: size))
                path.addRoundedRect(in: rect, cornerSize: CGSize(width: 6, height: 6))
            }
            .fill(Color.white.opacity(0.62), style: FillStyle(eoFill: true))
            RoundedRectangle(cornerRadius: 6)
                .stroke(Theme.accent, lineWidth: 2)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        }
        .animation(.snappy, value: walkIndex)
        .allowsHitTesting(false)
    }

    private func walkPanel(_ walk: [GuideWalkPoint], _ point: GuideWalkPoint) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("How to read it · \(walkIndex + 1) of \(walk.count)", systemImage: "eye")
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.accent)
                Spacer()
                Button {
                    withAnimation(.snappy) { walkIndex = max(0, walkIndex - 1) }
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(walkIndex == 0)
                .accessibilityLabel("Previous point")
                Button {
                    withAnimation(.snappy) { walkIndex = min(walk.count - 1, walkIndex + 1) }
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(walkIndex >= walk.count - 1)
                .accessibilityLabel("Next point")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            Text(point.title)
                .font(.subheadline.weight(.semibold))
            InlineMathText(point.text, font: .subheadline)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.07), in: .rect(cornerRadius: 12))
    }

    // MARK: Formula, built in stages

    @ViewBuilder
    private func formulaBlock(_ latex: String) -> some View {
        let stages = step.build ?? []
        VStack(alignment: .trailing, spacing: 4) {
            FormulaBlock(latex: latex)
            if let label = step.label {
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        if !stages.isEmpty {
            let stage = stages[min(buildIndex, stages.count - 1)]
            section("Build it · stage \(min(buildIndex, stages.count - 1) + 1) of \(stages.count)", symbol: "square.stack.3d.up") {
                VStack(alignment: .leading, spacing: 10) {
                    FormulaBlock(latex: stage.latex)
                    InlineMathText(stage.say, font: .subheadline)
                    FrameScrubber(
                        count: stages.count,
                        caption: { "Stage \($0 + 1)" },
                        index: $buildIndex,
                        tint: Theme.accent)
                }
            }
        }
    }

    private var symbolTable: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 14, verticalSpacing: 10) {
            ForEach(step.symbols, id: \.self) { row in
                GridRow {
                    MathView(latex: row.symbol, size: 18)
                        .gridColumnAlignment(.leading)
                        .fixedSize()
                    InlineMathText(row.meaning, font: .subheadline)
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(Theme.accent)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: 16))
    }

    // MARK: Questions

    private func quizCard(_ quiz: GuideQuiz) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Quick question", systemImage: "checklist")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(Theme.accent)
            InlineMathText(quiz.question)
            ForEach(Array(quiz.choices.enumerated()), id: \.offset) { i, choice in
                Button {
                    withAnimation { quizChoice = i }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: quizSymbol(i, quiz))
                            .foregroundStyle(quizTint(i, quiz))
                        InlineMathText(choice, font: .subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .background(quizTint(i, quiz).opacity(quizChoice == nil ? 0.06 : 0.12), in: .rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: [])
            }
            if quizChoice != nil {
                InlineMathText(quiz.explanation, font: .subheadline)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.accent.opacity(0.08), in: .rect(cornerRadius: 10))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.accent.opacity(0.35)))
    }

    private func quizSymbol(_ i: Int, _ quiz: GuideQuiz) -> String {
        guard let quizChoice else { return "circle" }
        if i == quiz.correct { return "checkmark.circle.fill" }
        return i == quizChoice ? "xmark.circle.fill" : "circle"
    }

    private func quizTint(_ i: Int, _ quiz: GuideQuiz) -> Color {
        guard let quizChoice else { return .secondary }
        if i == quiz.correct { return .green }
        return i == quizChoice ? .red : .secondary
    }

    private func checkCard(_ check: GuideCheck) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Say it aloud, then check", systemImage: "questionmark.circle")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(Theme.accent)
            InlineMathText(check.question)
            if answerShown {
                InlineMathText(check.answer)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.accent.opacity(0.08), in: .rect(cornerRadius: 10))
            } else {
                Button("Show the answer") {
                    withAnimation { answerShown = true }
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.space, modifiers: [])
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.accent.opacity(0.35)))
    }
}

/// A thesis figure full screen, pinch to zoom. Thesis figures are drawn for
/// an A4 page, so on a phone they need a way to be read at their own size.
private struct FigureZoom: View {
    let figure: GuideFigureRef
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    if let image = UIImage(named: figure.asset) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: proxy.size.width * scale * pinch)
                            .padding()
                            .background(Color.white)
                    }
                }
            }
            .gesture(
                MagnifyGesture()
                    .updating($pinch) { value, state, _ in state = value.magnification }
                    .onEnded { value in scale = min(max(scale * value.magnification, 1), 5) }
            )
            .navigationTitle(figure.label ?? "Figure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        scale = max(1, scale / 1.4)
                    } label: {
                        Image(systemName: "minus.magnifyingglass")
                    }
                    .keyboardShortcut("-", modifiers: .command)
                    Button {
                        scale = min(5, scale * 1.4)
                    } label: {
                        Image(systemName: "plus.magnifyingglass")
                    }
                    .keyboardShortcut("+", modifiers: .command)
                }
            }
        }
    }
}
