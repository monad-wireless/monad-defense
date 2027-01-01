/// Practice borrows the explanation and prompt from the same course step.
/// A round lasts only until the reader leaves it. No review records are made.
struct PracticeItem: Hashable {
    let lessonTitle: String
    let step: GuideStep
    let check: GuideCheck
}

extension GuideLesson {
    var practiceItems: [PracticeItem] {
        steps.compactMap { step in
            if let check = step.check {
                return PracticeItem(lessonTitle: title, step: step, check: check)
            }
            // Ask a quiz without its choices so the reader has to recall the answer.
            if let quiz = step.quiz {
                let check = GuideCheck(question: quiz.question, answer: quiz.explanation)
                return PracticeItem(lessonTitle: title, step: step, check: check)
            }
            return nil
        }
    }
}

struct PracticeRound {
    private(set) var items: [PracticeItem]
    private(set) var index = 0
    private(set) var revealed = false
    private(set) var flagged: [PracticeItem] = []

    init(items: [PracticeItem]) {
        self.items = items
    }

    var current: PracticeItem? { items.indices.contains(index) ? items[index] : nil }

    mutating func reveal() {
        guard current != nil else { return }
        revealed = true
    }

    mutating func advance(retry: Bool) {
        guard revealed, let current else { return }
        if retry { flagged.append(current) }
        revealed = false
        index += 1
    }

    mutating func retryFlagged() {
        guard current == nil, !flagged.isEmpty else { return }
        self = PracticeRound(items: flagged)
    }
}
