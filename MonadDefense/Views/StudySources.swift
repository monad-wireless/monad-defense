import SwiftUI

/// A figure or equation uses its exact thesis label. Other references stay
/// visible in the source list, without guessing a chapter from a card title.
struct StudySources: View {
    let card: Card
    @Environment(CourseStore.self) private var course
    @State private var reference: GuideStep?

    private var labels: [String] {
        card.sources.compactMap { source in
            guard source.hasPrefix("thesis ") else { return nil }
            return String(source.dropFirst("thesis ".count))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(labels, id: \.self) { label in
                if let hit = course.guide?.locate(label: label) {
                    let step = hit.lesson.steps[hit.index]
                    Button { reference = step } label: {
                        Label(step.title, systemImage: "book.pages")
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.leading)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderless)
                    .help("Read the explanation without leaving this card")
                }
            }
            if !card.anchors.isEmpty || !card.sources.isEmpty {
                DisclosureGroup("Sources") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(card.sources, id: \.self) { source in
                            if source.hasPrefix("thesis "),
                               let url = ThesisLinks.reader(target: String(source.dropFirst("thesis ".count))) {
                                Link(destination: url) {
                                    Label(source, systemImage: "arrow.up.right.square")
                                }
                            } else {
                                Text(source).textSelection(.enabled)
                            }
                        }
                        ForEach(card.anchors, id: \.self) { Text($0).textSelection(.enabled) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .sheet(item: $reference) { step in
            NavigationStack {
                ScrollView {
                    StepView(step: step, lessonTitle: card.shortLabel).padding(20)
                }
                .navigationTitle("Course reference")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    StepBookmark(id: step.id)
                    Button("Done") { reference = nil }
                }
            }
            .environment(course.readState)
            #if targetEnvironment(macCatalyst)
            .frame(minWidth: 700, minHeight: 580)
            #endif
        }
    }
}
