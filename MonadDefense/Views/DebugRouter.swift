import SwiftUI

// MARK: - Screenshot and inspection routing (DEBUG only)
//
// Capturing a screenshot of one particular card, or of a session mid-answer,
// otherwise means tapping through the app by hand — which cannot be scripted
// and cannot be repeated identically when the design changes.
//
// This router opens a chosen session straight from launch. It lives inside
// `#if DEBUG` so it cannot exist in a release build: a launch argument that
// jumps into arbitrary app state is a debugging affordance, not a feature,
// and shipping one would be an invitation.
//
//   xcrun simctl launch <sim> Sibyx.monad-knowledge -DemoCards abbr-0011,abbr-0031
//   xcrun simctl launch <sim> Sibyx.monad-knowledge -DemoCards abbr-0003 -DemoReveal
//
// `-DemoReveal` opens each card with its answer already showing.

#if DEBUG

enum DebugRouter {
    private static var arguments: [String] { ProcessInfo.processInfo.arguments }

    /// Card ids named by `-DemoCards a,b,c`, in order.
    static var demoCardIDs: [String] {
        guard let index = arguments.firstIndex(of: "-DemoCards"),
            arguments.indices.contains(index + 1)
        else { return [] }
        return arguments[index + 1]
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Show every card with its answer open, for capturing a revealed state.
    static var revealsImmediately: Bool { arguments.contains("-DemoReveal") }

    /// Open the read-only card reader on this id — what following a graph
    /// link leads to. `-DemoReader abbr-0031`.
    static var demoReaderID: String? {
        guard let index = arguments.firstIndex(of: "-DemoReader"),
            arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }

    /// Render only a card's figures, for capturing a widget without the
    /// prose above it pushing the picture off screen. `-DemoFigures <id>`.
    static var demoFiguresID: String? {
        guard let index = arguments.firstIndex(of: "-DemoFigures"),
            arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }

    /// Open the Thesis tab on one guide step. `-DemoGuideStep m3-scale-map`.
    static var demoGuideStepID: String? {
        guard let index = arguments.firstIndex(of: "-DemoGuideStep"),
            arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }

    /// With `-DemoGuideStep`, show only that step's widget, so a screenshot of
    /// a chart is not pushed below the fold by the prose. `-DemoWidgetOnly`.
    static var widgetOnly: Bool { arguments.contains("-DemoWidgetOnly") }

    private static func value(after flag: String) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    /// Open on a tab: `-DemoTab curate|library|defense`.
    static var demoTab: String? { value(after: "-DemoTab") }

    /// With -DemoTab course, pass "topics" or a lesson ID such as t0-csi.
    static var demoPractice: String? { value(after: "-DemoPractice") }

    /// Open the Library on one paper: `-DemoPaper traag2019_c386`.
    static var demoPaper: String? { value(after: "-DemoPaper") }

    /// Point the app at a Desk API without typing: `-DeskServer <url> -DeskToken <token>`.
    /// For a simulator against a local `uvicorn`; the token lands in the Keychain.
    @MainActor
    static func configureServer(_ connection: DeskConnection) {
        guard let server = value(after: "-DeskServer"), let token = value(after: "-DeskToken") else { return }
        connection.save(address: server, token: token)
    }

    /// Grade one card Good at launch: `-DemoRecordReview <card id>`. A sync
    /// check between two simulators needs a review without driving the UI.
    @MainActor
    static func recordDemoReview(_ store: StudyStore) {
        guard let id = value(after: "-DemoRecordReview"), let card = store.cardsByID[id] else { return }
        store.record(rating: .good, for: card)
    }

    /// Mac screenshots without Screen Recording: `-DemoSnapshot <png path>`
    /// fixes the window at 1440 x 900 points, waits for the screen to settle,
    /// draws the window into a PNG at scale 2 (2880 x 1800, an App Store Mac
    /// size) and quits. Used by app-store/capture_mac.sh (2026-12-01).
    @MainActor
    static func snapshotIfAsked() {
        guard let path = value(after: "-DemoSnapshot") else { return }
        Task { @MainActor in
            guard
                let scene = UIApplication.shared.connectedScenes
                    .compactMap({ $0 as? UIWindowScene }).first
            else { exit(2) }
            let size = CGSize(width: 1440, height: 900)
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
            try? await Task.sleep(for: .seconds(6))
            guard let window = scene.keyWindow ?? scene.windows.first else { exit(3) }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2
            format.opaque = true
            // Catalyst puts a sheet in its own window, outside the main snapshot.
            let sheet = window.rootViewController?.presentedViewController?.view
            let surface: UIView = demoPractice == nil ? window : (sheet ?? window)
            let image = UIGraphicsImageRenderer(bounds: surface.bounds, format: format).image { _ in
                _ = surface.drawHierarchy(in: surface.bounds, afterScreenUpdates: true)
            }
            do {
                try image.pngData()?.write(to: URL(fileURLWithPath: path))
                exit(0)
            } catch {
                exit(4)
            }
        }
    }

    /// The session `-DemoCards` asks for, or nil when the flag is absent.
    @MainActor
    static func demoSession(from store: StudyStore) -> StudySession? {
        let cards = demoCardIDs.compactMap { store.cardsByID[$0] }
        guard !cards.isEmpty else { return nil }
        return StudySession(
            mode: .deck, title: "Preview", cards: cards, track: cards[0].track)
    }
}

/// A card's figures alone, on a plain ground. Debug-only: it exists so a
/// screenshot of one widget is reproducible, and it is not a screen the app
/// ever navigates to.
struct FigureGalleryView: View {
    let card: Card

    var body: some View {
        NavigationStack {
            ScrollView {
                FigureStack(figures: card.figures, tint: card.track.tint)
                    .padding()
            }
            .navigationTitle(card.shortLabel)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#endif
