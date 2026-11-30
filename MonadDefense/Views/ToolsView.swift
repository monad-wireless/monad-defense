import SwiftUI

// MARK: - Tools tab: the two jobs that are not study
//
// Curate decides (Desk banks and sessions, the phone texts for monad-app).
// Library reads (papers and claims with their evidence marked). Both were
// top-level tabs until 2026-11-30. They moved here when the app became a
// study app first; nothing about them changed.
//
// Each keeps its own navigation: the Library is a split view, and nesting it
// under another stack would break its columns. So this view only switches
// between the two, with a segmented control in the top bar.

struct ToolsView: View {
    enum Part: String, CaseIterable, Identifiable {
        case curate = "Curate"
        case library = "Library"

        var id: String { rawValue }
    }

    @State private var part: Part = ToolsView.initialPart

    var body: some View {
        Group {
            switch part {
            case .curate: NavigationStack { DeskHomeView() }
            case .library: LibraryView()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Picker("Tool", selection: $part) {
                ForEach(Part.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 360)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
    }

    private static var initialPart: Part {
        #if DEBUG
        if DebugRouter.demoPaper != nil || DebugRouter.demoTab == "library" { return .library }
        #endif
        return .curate
    }
}
