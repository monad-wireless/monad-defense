import SwiftUI

// MARK: - Activity diagram
//
// How a procedure runs: a test of a hypothesis, the pipeline of the measure,
// one minute of an estimator. Nodes sit one per row in declared order, in the
// column of their lane, so the bank carries no coordinates and a step added in
// the middle moves everything below it.
//
// The reader walks the diagram: one node is selected, its explanation shows
// under the picture, and the two buttons move to the node before and after.
// Edges are drawn over the laid-out nodes from their measured frames.

struct FlowFigureView: View {
    let flow: FlowFigure
    var tint: Color = Theme.accent

    @State private var selected: String?

    private var columns: [String?] { flow.lanes.isEmpty ? [nil] : flow.lanes.map(Optional.some) }
    private var current: FlowNode { flow.nodes.first { $0.id == selected } ?? flow.nodes[0] }
    private var currentIndex: Int { flow.nodes.firstIndex { $0.id == current.id } ?? 0 }

    /// Room on each side of the rows for the edges that run around nodes.
    private let gutter: CGFloat = 26
    private let rowGap: CGFloat = 26

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !flow.lanes.isEmpty { laneHeader }
            VStack(spacing: rowGap) {
                ForEach(flow.nodes) { node in row(node) }
            }
            .padding(.horizontal, gutter)
            .overlayPreferenceValue(FlowFrameKey.self) { anchors in
                GeometryReader { proxy in
                    edges(frames: anchors.mapValues { proxy[$0] })
                }
                .allowsHitTesting(false)
            }
            detail
        }
    }

    // MARK: Lanes and rows

    private var laneHeader: some View {
        HStack(spacing: 12) {
            ForEach(flow.lanes, id: \.self) { lane in
                Text(lane)
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, gutter)
    }

    private func row(_ node: FlowNode) -> some View {
        HStack(alignment: .center, spacing: 12) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, lane in
                Group {
                    if node.lane == lane {
                        nodeView(node)
                    } else {
                        Color.clear.frame(height: 1)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: Nodes

    private func nodeView(_ node: FlowNode) -> some View {
        let isSelected = node.id == current.id
        let stroke = isSelected ? tint : Color.secondary.opacity(0.7)
        let fill = isSelected ? tint.opacity(0.16) : Color.secondary.opacity(0.07)
        return Button {
            withAnimation(.snappy) { selected = node.id }
        } label: {
            Text(node.label)
                .font(.footnote.weight(isSelected ? .semibold : .regular))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, node.kind == "decision" ? 12 : 9)
                .padding(.horizontal, node.kind == "decision" ? 22 : 12)
                .frame(maxWidth: 420)
                .background { shape(node.kind).fill(fill) }
                .overlay {
                    shape(node.kind).stroke(
                        stroke,
                        style: StrokeStyle(lineWidth: node.kind == "end" ? 3 : 1.5, dash: node.kind == "data" ? [5, 3] : []))
                }
        }
        .buttonStyle(.plain)
        .anchorPreference(key: FlowFrameKey.self, value: .bounds) { [node.id: $0] }
        .accessibilityLabel("\(kindName(node.kind)): \(node.label)")
    }

    private func shape(_ kind: String) -> AnyShape {
        switch kind {
        case "start", "end": AnyShape(Capsule())
        case "decision": AnyShape(DecisionShape())
        case "data": AnyShape(Rectangle())
        default: AnyShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func kindName(_ kind: String) -> String {
        switch kind {
        case "start": "Start"
        case "end": "End"
        case "decision": "Decision"
        case "data": "Data"
        default: "Action"
        }
    }

    // MARK: Edges

    private func edges(frames: [String: CGRect]) -> some View {
        let order = Dictionary(uniqueKeysWithValues: flow.nodes.enumerated().map { ($1.id, $0) })
        var sideCount = (left: 0, right: 0)
        var routes: [(FlowEdge, [CGPoint])] = []
        let width = frames.values.map(\.maxX).max().map { $0 + gutter } ?? 0
        for edge in flow.edges {
            guard let a = frames[edge.source], let b = frames[edge.target],
                let ia = order[edge.source], let ib = order[edge.target]
            else { continue }
            if ib == ia + 1 {
                // The next row: straight down, with an elbow when the lane changes.
                let start = CGPoint(x: a.midX, y: a.maxY)
                let end = CGPoint(x: b.midX, y: b.minY)
                let midY = (start.y + end.y) / 2
                routes.append((edge, [start, CGPoint(x: start.x, y: midY), CGPoint(x: end.x, y: midY), end]))
            } else if ib > ia {
                // Further down: around the nodes between, on the right.
                let x = width - 6 - CGFloat(sideCount.right) * 7
                sideCount.right += 1
                routes.append((edge, [CGPoint(x: a.maxX, y: a.midY), CGPoint(x: x, y: a.midY), CGPoint(x: x, y: b.midY), CGPoint(x: b.maxX, y: b.midY)]))
            } else {
                // Back up: a loop, on the left.
                let x = 6 + CGFloat(sideCount.left) * 7
                sideCount.left += 1
                routes.append((edge, [CGPoint(x: a.minX, y: a.midY), CGPoint(x: x, y: a.midY), CGPoint(x: x, y: b.midY), CGPoint(x: b.minX, y: b.midY)]))
            }
        }
        return ZStack {
            ForEach(Array(routes.enumerated()), id: \.offset) { _, route in
                let (edge, points) = route
                let active = edge.source == current.id
                let colour = active ? tint : Color.secondary.opacity(0.6)
                Path { path in
                    path.move(to: points[0])
                    for p in points.dropFirst() { path.addLine(to: p) }
                }
                .stroke(colour, style: StrokeStyle(lineWidth: active ? 2 : 1.2, lineCap: .round, lineJoin: .round))
                arrowHead(at: points[points.count - 1], from: points[points.count - 2]).fill(colour)
                if let label = edge.label {
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(active ? tint : .secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(.background, in: .capsule)
                        .position(labelPoint(points))
                }
            }
        }
    }

    /// On the first long segment of the route, so the guard reads beside its decision.
    private func labelPoint(_ points: [CGPoint]) -> CGPoint {
        let a = points[0]
        let b = points[1]
        if abs(a.y - b.y) < 0.5 {
            // The route leaves sideways: label the vertical run that follows.
            let c = points[2]
            return CGPoint(x: b.x, y: b.y + (c.y - b.y) * 0.35)
        }
        return CGPoint(x: a.x, y: (a.y + b.y) / 2 + 1)
    }

    private func arrowHead(at tip: CGPoint, from origin: CGPoint) -> Path {
        let angle = atan2(tip.y - origin.y, tip.x - origin.x)
        let length: CGFloat = 8
        let spread: CGFloat = .pi / 7
        return Path { path in
            path.move(to: tip)
            path.addLine(to: CGPoint(x: tip.x - length * cos(angle - spread), y: tip.y - length * sin(angle - spread)))
            path.addLine(to: CGPoint(x: tip.x - length * cos(angle + spread), y: tip.y - length * sin(angle + spread)))
            path.closeSubpath()
        }
    }

    // MARK: Walk

    private var detail: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(kindName(current.kind)) \(currentIndex + 1) of \(flow.nodes.count)")
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(tint)
                Spacer()
                Button {
                    step(-1)
                } label: {
                    Image(systemName: "chevron.up")
                }
                .disabled(currentIndex == 0)
                .accessibilityLabel("Previous node")
                Button {
                    step(1)
                } label: {
                    Image(systemName: "chevron.down")
                }
                .disabled(currentIndex >= flow.nodes.count - 1)
                .accessibilityLabel("Next node")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            Text(current.label)
                .font(.subheadline.weight(.semibold))
            if let text = current.detail {
                InlineMathText(text, font: .subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.07), in: .rect(cornerRadius: 12))
    }

    private func step(_ delta: Int) {
        let next = min(max(currentIndex + delta, 0), flow.nodes.count - 1)
        withAnimation(.snappy) { selected = flow.nodes[next].id }
    }
}

/// A decision: a box with pointed ends. A true diamond wastes most of its area
/// on a phone, where the question is a sentence and not one word.
private struct DecisionShape: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = min(14, rect.width / 6)
        return Path { path in
            path.move(to: CGPoint(x: rect.minX + inset, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX + inset, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}

private struct FlowFrameKey: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}
