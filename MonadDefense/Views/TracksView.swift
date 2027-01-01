import SwiftUI

/// A deck opens for browsing. Only an explicit study action starts a session.
struct TracksView: View {
    @Environment(StudyStore.self) private var store
    @State private var session: StudySession?
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if Platform.isMac {
                        DeckSearch(query: $query, hint: "Search all study cards")
                    }
                    if query.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 {
                        CardPreviews(cards: store.searchCards(query, limit: store.studyCards.count), query: query)
                    } else {
                        ForEach(Track.allCases) { track in
                            let decks = store.decks(in: track)
                            if !decks.isEmpty {
                                deckList(track, decks: decks)
                            }
                        }
                    }
                }
                .padding(22)
                .readingColumn(960)
            }
            .navigationTitle("Decks")
            .phoneSearch(query: $query, hint: "Search all study cards")
            .navigationDestination(for: Deck.self) { deck in
                DeckContents(deck: deck)
            }
            .fullScreenCover(item: $session) { SessionView(session: $0) }
        }
    }

    private func deckList(_ track: Track, decks: [Deck]) -> some View {
        let stats = store.stats(for: track)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(track.displayName).font(.system(.title, design: .serif, weight: .semibold))
                    Text("\(stats.total) cards · \(stats.seen) seen · \(stats.due) due")
                        .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Quiz") { session = store.quizSession(track: track) }
                    .buttonStyle(.bordered).controlSize(.large)
            }
            Text("Open a deck to preview answers. Study starts a graded session.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(decks) { deck in
                Divider()
                HStack(spacing: 16) {
                    NavigationLink(value: deck) {
                        DeckLabel(deck: deck, stats: store.stats(over: store.cards(inDeck: deck.slug)))
                    }
                    .buttonStyle(.plain)
                    Button("Study") { session = store.deckSession(deck) }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .accessibilityLabel("Study \(deck.shortTitle)")
                }
                .padding(.vertical, 5)
            }
        }
    }
}

private struct DeckLabel: View {
    let deck: Deck
    let stats: StudyStore.TrackStats

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: Double(stats.seen) / Double(max(1, stats.total)), tint: Theme.accent, lineWidth: 4)
                Text("\(stats.total)").font(.subheadline.monospacedDigit().weight(.medium))
            }
            .frame(width: 42, height: 42)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(deck.shortTitle).font(.headline).fixedSize(horizontal: false, vertical: true)
                Text("\(stats.seen) of \(stats.total) seen · \(stats.due) due")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Color.primary.opacity(0.74))
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .frame(minHeight: 52)
        .contentShape(.rect)
    }
}

private struct DeckContents: View {
    let deck: Deck
    @Environment(StudyStore.self) private var store
    @State private var query = ""
    @State private var session: StudySession?

    var body: some View {
        let cards = query.trimmingCharacters(in: .whitespaces).count < 2
            ? store.cards(inDeck: deck.slug)
            : store.searchCards(query, limit: store.studyCards.count).filter { $0.deck == deck.slug }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if Platform.isMac { DeckSearch(query: $query, hint: "Search this deck") }
                CardPreviews(cards: cards, query: query)
            }
            .padding(20)
            .readingColumn(820)
        }
        .navigationTitle(deck.shortTitle)
        .navigationBarTitleDisplayMode(.inline)
        .phoneSearch(query: $query, hint: "Search this deck")
        .toolbar {
            Button("Study \(cards.count)") {
                session = StudySession(mode: .deck, title: deck.shortTitle, cards: cards.shuffled(), track: deck.track)
            }
            .disabled(cards.isEmpty)
        }
        .fullScreenCover(item: $session) { SessionView(session: $0) }
    }
}

private extension View {
    @ViewBuilder
    func phoneSearch(query: Binding<String>, hint: String) -> some View {
        if Platform.isMac { self }
        else { searchable(text: query, placement: .navigationBarDrawer(displayMode: .always), prompt: hint) }
    }
}

private struct DeckSearch: View {
    @Binding var query: String
    let hint: String
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Button { focused = true } label: { Image(systemName: "magnifyingglass") }
                .buttonStyle(.plain)
                .keyboardShortcut("f", modifiers: .command)
                .accessibilityLabel("Find cards")
            TextField(hint, text: $query).textFieldStyle(.plain).focused($focused)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).accessibilityLabel("Clear search")
            }
        }
        .padding(12)
        .background(.background.secondary, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(focused ? 1 : 0)))
    }
}

private struct CardPreviews: View {
    let cards: [Card]
    let query: String
    @State private var reading: Card?

    var body: some View {
        if cards.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                Text("Preview answers without grading")
                    .font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 14)
                ForEach(cards) { card in
                    Divider()
                    StudyRow(title: card.shortLabel, detail: card.prompt.trimmingCharacters(in: .whitespacesAndNewlines),
                             symbol: card.kind.symbol) { reading = card }
                }
            }
            .sheet(item: $reading) { CardReaderView(card: $0) }
        }
    }
}
