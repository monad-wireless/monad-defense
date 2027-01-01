/// A due review ends when the due cards run out. Learning new material
/// is a separate choice, so a queue labelled "2 due" really has two cards.
struct ReviewPlan {
    let cards: [Card]
    let learning: Bool

    init(due: [Card], unseen: [Card]) {
        learning = due.isEmpty
        cards = learning ? unseen : due
    }

    var count: Int { learning ? min(10, cards.count) : cards.count }
    var shortCount: Int { min(5, count) }

    func title(short: Bool) -> String {
        let amount = short ? shortCount : count
        let verb = learning ? "Learn" : "Review"
        return "\(verb) \(amount) \(learning ? "new " : "")\(amount == 1 ? "card" : "cards")"
    }

    func batch(short: Bool) -> [Card] {
        let pool = learning ? cards.shuffled() : cards
        return Array(pool.prefix(short ? shortCount : count))
    }
}

/// Multiple choice is scored at selection. A self-assessment counts only
/// after the reader gives a rating. Neither depends on advancing the pager.
struct SessionTally {
    private(set) var answered = 0
    private(set) var missed: [Card] = []
    var correct: Int { answered - missed.count }

    mutating func record(_ card: Card, rating: FSRSRating) {
        answered += 1
        if rating == .again { missed.append(card) }
    }
}
