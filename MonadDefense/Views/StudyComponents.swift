import SwiftUI

/// The same reading action is available on Today and in the course outline.
struct ReadingTarget {
    let lesson: GuideLesson
    let index: Int
    var route: LessonRoute { LessonRoute(lessonID: lesson.id, start: index) }
    var title: String { lesson.steps[index].title }
    var detail: String { "\(lesson.title) · Step \(index + 1) of \(lesson.steps.count)" }

    init?(_ hit: (lesson: GuideLesson, index: Int)?) {
        guard let hit, hit.lesson.steps.indices.contains(hit.index) else { return nil }
        lesson = hit.lesson
        index = hit.index
    }
}

struct StudyBanner: View {
    let section: String
    let title: String
    let detail: String
    let actionTitle: String
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            ViewThatFits(in: .horizontal) {
                if !typeSize.isAccessibilitySize {
                    HStack(spacing: 0) {
                        copy.frame(minWidth: 350, maxWidth: 580, alignment: .leading)
                        Spacer(minLength: 190)
                    }
                    .padding(30)
                }
                copy.padding(22)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background {
                ZStack {
                    LinearGradient(colors: [Theme.ink, Color(red: 0.125, green: 0.18, blue: 0.41)],
                                   startPoint: .bottomLeading, endPoint: .topTrailing)
                    WaveField()
                }
            }
            .clipShape(.rect(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.13), lineWidth: 1))
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(section.uppercased())
                .font(.caption.weight(.bold)).tracking(1.4)
                .foregroundStyle(Color(red: 0.69, green: 0.83, blue: 1))
            Text(title)
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Text(actionTitle)
                Image(systemName: "arrow.right")
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 17)
            .frame(minHeight: 40)
            .background(.white, in: .capsule)
            .foregroundStyle(Theme.ink)
            .padding(.top, 10)
        }
        .multilineTextAlignment(.leading)
    }
}

/// Decorative wavefronts. The mask keeps the text legible as the window narrows.
private struct WaveField: View {
    var body: some View {
        Canvas { context, size in
            let wide = size.width > 600
            let start = size.width * (wide ? 0.51 : 0.32)
            let width = size.width - start
            let gradient = Gradient(colors: [.clear, Theme.accentDark, .cyan, .mint])
            for row in 0..<38 {
                let t = Double(row) / 37
                var path = Path()
                for column in 0...128 {
                    let u = Double(column) / 128
                    let a = sin(u * 7.8 + t * 3.1)
                    let b = cos(u * 13.2 - t * 1.7)
                    let y = 0.49 + 0.53 * (t - 0.5) + 0.21 * a + 0.105 * b
                    let point = CGPoint(x: start + u * width, y: size.height * y)
                    if column == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                context.opacity = (wide ? 0.77 : 0.19) * (1 - 0.6 * t)
                context.stroke(path, with: .linearGradient(gradient, startPoint: CGPoint(x: start, y: 0),
                                                          endPoint: CGPoint(x: size.width, y: 0)), lineWidth: 1)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct StudyRow: View {
    let title: String
    let detail: String
    let symbol: String
    var tint = Theme.accent
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.11), in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.primary.opacity(0.74))
                }
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
    }
}

extension View {
    func studyPanel() -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.quaternary, lineWidth: 0.7))
    }
}
