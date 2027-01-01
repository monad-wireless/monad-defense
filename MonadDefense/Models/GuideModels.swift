import Foundation

// MARK: - Thesis guide (read-only bundled content)
//
// The guide is the course on the thesis. It walks the reader through the
// document in order, from school-level mathematics to its own equations,
// figures, tables, hypotheses and models. It is compiled from the vault guide
// notes (`edu/guides/thesis/`) by `monad-knowledge edu guide compile` into
// `Resources/ThesisGuide.json`.
//
// Unlike the deck bank it is not scheduled. Reading a step marks it read and
// nothing else: a guided walk is not a test, and grading it would push the
// reader to skip what they do not yet understand.

struct ThesisGuide: Decodable {
    let schemaVersion: Int
    let guide: String
    let title: String
    let thesisRevision: String
    let guideVersion: String
    let generatedAt: String
    let modules: [GuideModule]

    static let supportedSchemaVersion = 1

    /// The bundled guide, or `nil` when the bank is absent or from a newer
    /// compiler. The tab then says so instead of crashing the whole app —
    /// the deck bank, which the rest of the app needs, is unaffected.
    static func loadBundled() -> ThesisGuide? {
        guard let url = Bundle.main.url(forResource: "ThesisGuide", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else { return nil }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let guide = try? decoder.decode(ThesisGuide.self, from: data),
            guide.schemaVersion == supportedSchemaVersion
        else { return nil }
        return guide
    }

    var lessons: [GuideLesson] { modules.flatMap(\.lessons) }

    // Foundations share the reader and search index, but have their own
    // progress. Adding a primer must not send Continue back to chapter zero.
    var foundations: GuideModule? { modules.first(where: \.isFoundations) }
    var thesisLessons: [GuideLesson] { modules.filter { !$0.isFoundations }.flatMap(\.lessons) }
    /// Number of steps needed to complete the course on Today.
    var stepCount: Int { thesisLessons.reduce(0) { $0 + $1.steps.count } }

    func module(of lesson: GuideLesson) -> GuideModule? {
        modules.first { $0.lessons.contains { $0.id == lesson.id } }
    }

    /// The lesson and step index that hold a step id.
    func locate(step id: String) -> (lesson: GuideLesson, index: Int)? {
        lessons.firstStep { $0.id == id }
    }

    /// The first step that explains a thesis `\label`, for a universal link.
    func locate(label: String) -> (lesson: GuideLesson, index: Int)? {
        // A primer can reuse a figure. Its canonical link opens the chapter.
        let ordered = thesisLessons + (foundations?.lessons ?? [])
        return ordered.firstStep { $0.refs?.contains(label) == true }
    }

    /// Steps whose title or text holds `query`, for the search field.
    func search(_ query: String, limit: Int = 40) -> [(lesson: GuideLesson, index: Int, step: GuideStep)] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard needle.count >= 2 else { return [] }
        var hits: [(GuideLesson, Int, GuideStep)] = []
        for lesson in lessons {
            for (i, step) in lesson.steps.enumerated() where step.matches(needle) {
                hits.append((lesson, i, step))
                if hits.count == limit { return hits }
            }
        }
        return hits
    }
}

struct GuideModule: Decodable, Identifiable, Hashable {
    let id: String
    let slug: String
    let order: Int
    let title: String
    let subtitle: String
    let intro: String
    let lessons: [GuideLesson]

    var stepCount: Int { lessons.reduce(0) { $0 + $1.steps.count } }
    var code: String { id.uppercased() }
    var isFoundations: Bool { id == "t0" }
}

struct GuideLesson: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    /// Where in the thesis the lesson lives, e.g. "Chapter 5, Section 5.2".
    let thesis: String
    let summary: String
    let steps: [GuideStep]

    static func == (lhs: GuideLesson, rhs: GuideLesson) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Array where Element == GuideLesson {
    func firstStep(where matches: (GuideStep) -> Bool) -> (lesson: GuideLesson, index: Int)? {
        for lesson in self {
            if let index = lesson.steps.firstIndex(where: matches) { return (lesson, index) }
        }
        return nil
    }
}

enum GuideStepKind: String, Decodable {
    case idea, equation, figure
}

struct GuideStep: Decodable, Identifiable, Hashable {
    let id: String
    let kind: GuideStepKind
    let title: String
    /// Light markdown: paragraphs, `-` and `1.` lists, pipe tables, `**bold**`
    /// and `$inline maths$`.
    let body: String
    let latex: String?
    /// The printed thesis number, e.g. "Eq. (5.2)" or "Table 7.1".
    let label: String?
    let symbols: [GuideSymbol]
    /// The formula assembled in stages, one sentence per stage.
    let build: [GuideBuildStage]?
    let implies: [String]
    let widget: GuideWidgetRef?
    /// A figure of the thesis, with what to look at in order.
    let figure: GuideFigureRef?
    /// Drawn figures: plots, tables, diagrams, activity diagrams.
    let figures: [Figure]?
    let check: GuideCheck?
    let quiz: GuideQuiz?
    let anchors: [String]
    /// The thesis `\label`s the step explains, figure first: the keys of the
    /// links to and from the thesis reader (`ThesisLinks`).
    let refs: [String]?

    static func == (lhs: GuideStep, rhs: GuideStep) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    func matches(_ needle: String) -> Bool {
        title.localizedCaseInsensitiveContains(needle)
            || body.localizedCaseInsensitiveContains(needle)
            || (label?.localizedCaseInsensitiveContains(needle) ?? false)
            || (figure?.label?.localizedCaseInsensitiveContains(needle) ?? false)
            || implies.contains { $0.localizedCaseInsensitiveContains(needle) }
    }
}

struct GuideSymbol: Decodable, Hashable {
    /// LaTeX of the symbol.
    let symbol: String
    let meaning: String
}

struct GuideBuildStage: Decodable, Hashable {
    let latex: String
    let say: String
}

/// One thing to look at in a figure. `region` is `[x, y, w, h]` in the unit
/// square with the origin at top-left; absent means the whole picture.
struct GuideWalkPoint: Decodable, Hashable {
    let title: String
    let text: String
    let region: [Double]?

    var rect: CGRect? {
        guard let region, region.count == 4 else { return nil }
        return CGRect(x: region[0], y: region[1], width: region[2], height: region[3])
    }
}

struct GuideFigureRef: Decodable, Hashable {
    /// Filename in the bundled `Guide/` folder (flattened into the bundle).
    let asset: String
    let label: String?
    let caption: String
    let walk: [GuideWalkPoint]?
}

struct GuideCheck: Decodable, Hashable {
    let question: String
    let answer: String
}

/// A multiple-choice question answered in place. It is not graded into the
/// review schedule: the cards are for that.
struct GuideQuiz: Decodable, Hashable {
    let question: String
    let choices: [String]
    let correct: Int
    let explanation: String
}

/// One of the closed set of widget ids in `monad_knowledge/edu/guide.py:WIDGETS`.
/// An id this build does not implement renders as a placeholder, so a guide
/// compiled by a newer pipeline degrades instead of failing to decode.
struct GuideWidgetRef: Decodable, Hashable {
    let id: String
    let params: [String: GuideParam]

    func string(_ key: String) -> String? {
        if case .string(let s) = params[key] { return s }
        return nil
    }
}

enum GuideParam: Decodable, Hashable {
    case string(String)
    case number(Double)
    case bool(Bool)

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let b = try? c.decode(Bool.self) {
            self = .bool(b)
        } else if let d = try? c.decode(Double.self) {
            self = .number(d)
        } else {
            self = .string(try c.decode(String.self))
        }
    }
}
