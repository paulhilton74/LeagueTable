import SwiftUI

struct DartboardView: View {
    var lastHit: DartHit?
    var enabled: Bool
    var onHit: (DartHit) -> Void

    @State private var marker: CGPoint?
    @State private var flashLabel: String?
    @State private var zoom = BoardZoom()
    @State private var pinchStart: CGFloat = 1
    @State private var panStart: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            let controlsHeight: CGFloat = 36
            let side = min(proxy.size.width, max(0, proxy.size.height - controlsHeight - 4))
            VStack(spacing: 4) {
                boardSurface(side: side)
                zoomControls(side: side)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: lastHit?.id) { _, newValue in
            if newValue == nil {
                marker = nil
                flashLabel = nil
            }
        }
    }

    private func boardSurface(side: CGFloat) -> some View {
        ZStack {
            ZStack {
                Canvas { context, size in
                    drawBoard(context: context, size: size)
                }
                .accessibilityHidden(true)

                if let marker {
                    Circle()
                        .fill(Theme.gold)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.black.opacity(0.7), lineWidth: 1))
                        .position(marker)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: side, height: side)
            .scaleEffect(zoom.scale)
            .offset(zoom.pan)

            if let flashLabel {
                Text(flashLabel)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.72), in: Capsule())
                    .allowsHitTesting(false)
            }
        }
        .frame(width: side, height: side)
        .clipped()
        .contentShape(Rectangle())
        .gesture(boardGestures(side: side))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("dartboard")
        .accessibilityLabel("Dartboard")
        .accessibilityValue(zoom.scale > 1.01 ? "Zoomed \(zoomLabel)" : "Full board")
        .accessibilityHint("Tap where the dart landed. Pinch to zoom in on doubles and trebles.")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func zoomControls(side: CGFloat) -> some View {
        HStack(spacing: 8) {
            if zoom.scale <= 1.01 {
                Text("Pinch or tap + to zoom")
                    .foregroundStyle(Theme.cream.opacity(0.85))
                    .accessibilityIdentifier("zoomHint")
            } else {
                Text("\(zoomLabel) · drag to aim")
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("zoomLevel")
            }

            Spacer(minLength: 4)

            zoomButton(systemName: "minus.magnifyingglass", identifier: "zoomOutButton", label: "Zoom out") {
                applyScale(zoom.scale - 0.75, side: side)
            }
            .disabled(zoom.scale <= BoardZoom.minimumScale + 0.01)
            .opacity(zoom.scale <= BoardZoom.minimumScale + 0.01 ? 0.35 : 1)

            zoomButton(systemName: "plus.magnifyingglass", identifier: "zoomInButton", label: "Zoom in") {
                applyScale(zoom.scale + 0.75, side: side)
            }
            .disabled(zoom.scale >= BoardZoom.maximumScale - 0.01)
            .opacity(zoom.scale >= BoardZoom.maximumScale - 0.01 ? 0.35 : 1)

            if zoom.scale > 1.01 {
                Button {
                    applyScale(1, side: side)
                } label: {
                    Text("Full board")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.cream)
                        .padding(.horizontal, 8)
                        .frame(height: 32)
                        .background(.black.opacity(0.62), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("zoomResetButton")
                .accessibilityLabel("Show the full board")
            }
        }
        .font(.caption.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(height: 36)
        .padding(.horizontal, 2)
    }

    private func zoomButton(systemName: String, identifier: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.cream)
                .frame(width: 32, height: 32)
                .background(.black.opacity(0.62), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(label)
    }

    private var zoomLabel: String {
        String(format: "%.1f×", zoom.scale)
    }

    private func boardGestures(side: CGFloat) -> some Gesture {
        let tap = SpatialTapGesture()
            .onEnded { value in
                guard enabled else { return }
                handleTap(value.location, side: side)
            }

        let pinch = MagnifyGesture()
            .onChanged { value in
                zoom.setScale(pinchStart * value.magnification, side: side)
            }
            .onEnded { _ in
                pinchStart = zoom.scale
                panStart = zoom.pan
            }

        let pan = DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard zoom.scale > BoardZoom.minimumScale + 0.01 else { return }
                zoom.setPan(
                    CGSize(
                        width: panStart.width + value.translation.width,
                        height: panStart.height + value.translation.height
                    ),
                    side: side
                )
            }
            .onEnded { _ in
                panStart = zoom.pan
            }

        return tap.simultaneously(with: pinch).simultaneously(with: pan)
    }

    private func applyScale(_ newScale: CGFloat, side: CGFloat) {
        zoom.setScale(newScale, side: side)
        pinchStart = zoom.scale
        panStart = zoom.pan
    }

    private func handleTap(_ location: CGPoint, side: CGFloat) {
        let boardLocation = zoom.boardPoint(fromScreen: location, side: side)
        let layout = BoardLayout(side: side)
        let dx = Double(boardLocation.x - layout.center.x) / Double(layout.scoringRadius)
        let dy = Double(boardLocation.y - layout.center.y) / Double(layout.scoringRadius)
        let hit = DartboardGeometry.hit(normalizedX: dx, normalizedY: dy)
        marker = boardLocation
        flashLabel = hit.shortLabel
        onHit(hit)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            if flashLabel == hit.shortLabel {
                flashLabel = nil
            }
        }
    }

    private func drawBoard(context: GraphicsContext, size: CGSize) {
        let layout = BoardLayout(side: min(size.width, size.height))
        let center = layout.center
        let scoring = layout.scoringRadius

        context.fill(
            Path(ellipseIn: CGRect(
                x: center.x - layout.surroundRadius,
                y: center.y - layout.surroundRadius,
                width: layout.surroundRadius * 2,
                height: layout.surroundRadius * 2
            )),
            with: .color(Theme.boardSurround)
        )

        for (index, segment) in DartboardGeometry.segmentsClockwiseFromTop.enumerated() {
            let start = angle(forIndex: index, edge: .start)
            let end = angle(forIndex: index, edge: .end)
            let dark = index.isMultiple(of: 2)
            let single = dark ? Theme.boardBlack : Theme.boardCream
            let ring = dark ? Theme.boardRed : Theme.boardGreen

            fillWedge(context, center: center, inner: scoring * DartboardGeometry.outerBullRadius, outer: scoring * DartboardGeometry.tripleInnerRadius, start: start, end: end, color: single)
            fillWedge(context, center: center, inner: scoring * DartboardGeometry.tripleInnerRadius, outer: scoring * DartboardGeometry.tripleOuterRadius, start: start, end: end, color: ring)
            fillWedge(context, center: center, inner: scoring * DartboardGeometry.tripleOuterRadius, outer: scoring * DartboardGeometry.doubleInnerRadius, start: start, end: end, color: single)
            fillWedge(context, center: center, inner: scoring * DartboardGeometry.doubleInnerRadius, outer: scoring * DartboardGeometry.doubleOuterRadius, start: start, end: end, color: ring)

            let direction = DartboardGeometry.centreDirection(forSegment: segment)
            let labelPoint = CGPoint(
                x: center.x + direction.x * layout.numberRadius,
                y: center.y + direction.y * layout.numberRadius
            )
            context.draw(
                Text("\(segment)")
                    .font(.system(size: max(11, scoring * 0.11), weight: .bold, design: .rounded))
                    .foregroundColor(Theme.cream),
                at: labelPoint
            )
        }

        fillCircle(context, center: center, radius: scoring * DartboardGeometry.outerBullRadius, color: Theme.boardGreen)
        fillCircle(context, center: center, radius: scoring * DartboardGeometry.innerBullRadius, color: Theme.boardRed)

        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.innerBullRadius)
        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.outerBullRadius)
        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.tripleInnerRadius)
        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.tripleOuterRadius)
        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.doubleInnerRadius)
        strokeCircle(context, center: center, radius: scoring * DartboardGeometry.doubleOuterRadius)

        for index in 0..<20 {
            let start = angle(forIndex: index, edge: .start)
            var path = Path()
            path.move(to: point(center: center, radius: scoring * DartboardGeometry.outerBullRadius, degrees: start))
            path.addLine(to: point(center: center, radius: scoring * DartboardGeometry.doubleOuterRadius, degrees: start))
            context.stroke(path, with: .color(Theme.boardWire.opacity(0.85)), lineWidth: 1)
        }

        if let lastHit, !lastHit.isMiss {
            highlight(hit: lastHit, context: context, layout: layout)
        }
    }

    private func highlight(hit: DartHit, context: GraphicsContext, layout: BoardLayout) {
        let center = layout.center
        let scoring = layout.scoringRadius
        if hit.segment == 25 {
            let radius = hit.multiplier == .double ? scoring * DartboardGeometry.innerBullRadius : scoring * DartboardGeometry.outerBullRadius
            strokeCircle(context, center: center, radius: radius, color: Theme.gold, lineWidth: 3)
            return
        }
        guard let index = DartboardGeometry.segmentsClockwiseFromTop.firstIndex(of: hit.segment) else { return }
        let start = angle(forIndex: index, edge: .start)
        let end = angle(forIndex: index, edge: .end)
        let inner: Double
        let outer: Double
        switch hit.multiplier {
        case .triple:
            inner = DartboardGeometry.tripleInnerRadius
            outer = DartboardGeometry.tripleOuterRadius
        case .double:
            inner = DartboardGeometry.doubleInnerRadius
            outer = DartboardGeometry.doubleOuterRadius
        case .single:
            inner = DartboardGeometry.outerBullRadius
            outer = DartboardGeometry.tripleInnerRadius
        }
        var path = wedgePath(center: center, inner: scoring * inner, outer: scoring * outer, start: start, end: end)
        context.stroke(path, with: .color(Theme.gold), lineWidth: 2.5)
        path = wedgePath(center: center, inner: scoring * DartboardGeometry.tripleOuterRadius, outer: scoring * DartboardGeometry.doubleInnerRadius, start: start, end: end)
        if hit.multiplier == .single {
            context.stroke(path, with: .color(Theme.gold.opacity(0.8)), lineWidth: 1.5)
        }
    }

    private enum Edge { case start, end }

    private func angle(forIndex index: Int, edge: Edge) -> Double {
        let centre = Double(index) * DartboardGeometry.sectorAngle
        switch edge {
        case .start: return centre - DartboardGeometry.sectorAngle / 2
        case .end: return centre + DartboardGeometry.sectorAngle / 2
        }
    }

    private func fillWedge(_ context: GraphicsContext, center: CGPoint, inner: CGFloat, outer: CGFloat, start: Double, end: Double, color: Color) {
        context.fill(wedgePath(center: center, inner: inner, outer: outer, start: start, end: end), with: .color(color))
    }

    private func wedgePath(center: CGPoint, inner: CGFloat, outer: CGFloat, start: Double, end: Double) -> Path {
        var path = Path()
        let steps = 8
        path.move(to: point(center: center, radius: outer, degrees: start))
        for step in 1...steps {
            let t = start + (end - start) * Double(step) / Double(steps)
            path.addLine(to: point(center: center, radius: outer, degrees: t))
        }
        for step in 0...steps {
            let t = end - (end - start) * Double(step) / Double(steps)
            path.addLine(to: point(center: center, radius: inner, degrees: t))
        }
        path.closeSubpath()
        return path
    }

    private func point(center: CGPoint, radius: CGFloat, degrees: Double) -> CGPoint {
        let radians = degrees * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(sin(radians)),
            y: center.y - radius * CGFloat(cos(radians))
        )
    }

    private func fillCircle(_ context: GraphicsContext, center: CGPoint, radius: CGFloat, color: Color) {
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .color(color)
        )
    }

    private func strokeCircle(_ context: GraphicsContext, center: CGPoint, radius: CGFloat, color: Color = Theme.boardWire, lineWidth: CGFloat = 1) {
        context.stroke(
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .color(color),
            lineWidth: lineWidth
        )
    }
}

private struct BoardLayout {
    let side: CGFloat
    var center: CGPoint { CGPoint(x: side / 2, y: side / 2) }
    var surroundRadius: CGFloat { side * 0.49 }
    var scoringRadius: CGFloat { side * 0.40 }
    var numberRadius: CGFloat { side * 0.455 }
}
