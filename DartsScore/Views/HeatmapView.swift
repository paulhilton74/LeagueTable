import SwiftUI

struct HeatmapView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    @State private var playerName = ""
    @State private var kind: GameKind?
    @State private var selectedBed: BedKey?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    pickers
                    let heatmap = store.heatmap(for: playerName, kind: kind)
                    summary(heatmap)
                    HeatmapBoardView(heatmap: heatmap, selectedBed: $selectedBed)
                        .aspectRatio(1, contentMode: .fit)
                        .padding(.horizontal, 8)
                    selectionDetail(heatmap)
                    mostHitList(heatmap)
                    Text("Darts entered as a visit total have no landing spot, so they are not shown here.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Dart heatmap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("heatmapDoneButton")
                }
            }
            .onAppear {
                if playerName.isEmpty {
                    playerName = store.heatmapPlayerNames.first ?? ""
                }
            }
        }
    }

    private var pickers: some View {
        VStack(spacing: 10) {
            Picker("Player", selection: $playerName) {
                ForEach(store.heatmapPlayerNames, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("heatmapPlayerPicker")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    gameChip(title: "All games", value: nil)
                    ForEach(GameKind.allCases) { game in
                        gameChip(title: game.title, value: game)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .onChange(of: playerName) { _, _ in selectedBed = nil }
        .onChange(of: kind) { _, _ in selectedBed = nil }
    }

    private func gameChip(title: String, value: GameKind?) -> some View {
        let selected = kind == value
        return Button {
            kind = value
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? Color.black : Theme.cream)
                .background(selected ? Theme.gold : Theme.panelRaised, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("heatmapGame-\(title)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func summary(_ heatmap: DartHeatmap) -> some View {
        HStack(spacing: 8) {
            summaryTile(title: "Darts", value: "\(heatmap.totalDarts)", id: "heatmapTotalDarts")
            summaryTile(title: "Landed", value: "\(heatmap.landedDarts)", id: "heatmapLandedDarts")
            summaryTile(title: "Misses", value: "\(heatmap.misses)", id: "heatmapMisses")
        }
        .padding(.horizontal, 16)
    }

    private func summaryTile(title: String, value: String, id: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.weight(.heavy).monospacedDigit())
                .foregroundStyle(Theme.cream)
                .accessibilityIdentifier(id)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func selectionDetail(_ heatmap: DartHeatmap) -> some View {
        Group {
            if let selectedBed {
                let count = heatmap.count(segment: selectedBed.segment, multiplier: selectedBed.multiplier)
                Text("\(selectedBed.label): \(count) \(count == 1 ? "dart" : "darts")")
                    .accessibilityIdentifier("heatmapSelection")
            } else if heatmap.totalDarts == 0 {
                Text("No darts recorded yet for this selection.")
                    .accessibilityIdentifier("heatmapSelection")
            } else {
                Text("Tap a bed on the board to see its count. Brighter beds were hit more often.")
                    .accessibilityIdentifier("heatmapSelection")
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.gold)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func mostHitList(_ heatmap: DartHeatmap) -> some View {
        let top = Array(heatmap.mostHit.prefix(5))
        if !top.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Most hit")
                    .font(.headline)
                    .foregroundStyle(Theme.gold)
                ForEach(top, id: \.bed) { item in
                    HStack {
                        Text(item.bed.label)
                            .foregroundStyle(Theme.cream)
                        Spacer()
                        Text("\(item.count)")
                            .font(.body.weight(.bold).monospacedDigit())
                            .foregroundStyle(Theme.cream)
                    }
                    .font(.subheadline)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 16)
            .accessibilityIdentifier("heatmapMostHit")
        }
    }
}

/// A dartboard that shades each bed by how often it was hit and prints the count on it.
struct HeatmapBoardView: View {
    let heatmap: DartHeatmap
    @Binding var selectedBed: BedKey?

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            Canvas { context, size in
                draw(context: context, side: min(size.width, size.height))
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .onTapGesture { location in
                select(at: location, side: side)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("heatmapBoard")
            .accessibilityLabel("Dart heatmap")
            .accessibilityValue("\(heatmap.landedDarts) darts on the board")
        }
    }

    private func select(at location: CGPoint, side: CGFloat) {
        let layout = HeatmapLayout(side: side)
        let x = Double(location.x - layout.center.x) / Double(layout.scoringRadius)
        let y = Double(location.y - layout.center.y) / Double(layout.scoringRadius)
        let hit = DartboardGeometry.hit(normalizedX: x, normalizedY: y)
        guard !hit.isMiss else {
            selectedBed = nil
            return
        }
        let bed = BedKey(segment: hit.segment, multiplier: hit.multiplier)
        selectedBed = selectedBed == bed ? nil : bed
    }

    private func draw(context: GraphicsContext, side: CGFloat) {
        let layout = HeatmapLayout(side: side)
        let center = layout.center
        let scoring = layout.scoringRadius
        let highest = max(heatmap.highestCount, 1)

        context.fill(circle(center: center, radius: layout.surroundRadius), with: .color(Theme.boardSurround))

        for (index, segment) in DartboardGeometry.segmentsClockwiseFromTop.enumerated() {
            let start = Double(index) * DartboardGeometry.sectorAngle - DartboardGeometry.sectorAngle / 2
            let end = start + DartboardGeometry.sectorAngle
            let dark = index.isMultiple(of: 2)
            let single = dark ? Theme.boardBlack : Theme.boardCream
            let ring = dark ? Theme.boardRed : Theme.boardGreen

            bed(context, center: center, scoring: scoring, segment: segment, multiplier: .single,
                inner: DartboardGeometry.outerBullRadius, outer: DartboardGeometry.tripleInnerRadius,
                start: start, end: end, color: single, highest: highest)
            bed(context, center: center, scoring: scoring, segment: segment, multiplier: .triple,
                inner: DartboardGeometry.tripleInnerRadius, outer: DartboardGeometry.tripleOuterRadius,
                start: start, end: end, color: ring, highest: highest)
            bed(context, center: center, scoring: scoring, segment: segment, multiplier: .single,
                inner: DartboardGeometry.tripleOuterRadius, outer: DartboardGeometry.doubleInnerRadius,
                start: start, end: end, color: single, highest: highest)
            bed(context, center: center, scoring: scoring, segment: segment, multiplier: .double,
                inner: DartboardGeometry.doubleInnerRadius, outer: DartboardGeometry.doubleOuterRadius,
                start: start, end: end, color: ring, highest: highest)

            let direction = DartboardGeometry.centreDirection(forSegment: segment)
            context.draw(
                Text("\(segment)")
                    .font(.system(size: max(10, scoring * 0.1), weight: .bold, design: .rounded))
                    .foregroundColor(Theme.cream),
                at: CGPoint(x: center.x + direction.x * layout.numberRadius, y: center.y + direction.y * layout.numberRadius)
            )
        }

        bullBed(context, center: center, radius: scoring * DartboardGeometry.outerBullRadius, color: Theme.boardGreen,
                bed: BedKey(segment: 25, multiplier: .single), highest: highest, fontSize: max(9, scoring * 0.07))
        bullBed(context, center: center, radius: scoring * DartboardGeometry.innerBullRadius, color: Theme.boardRed,
                bed: BedKey(segment: 25, multiplier: .double), highest: highest, fontSize: max(9, scoring * 0.06))

        for radius in [DartboardGeometry.innerBullRadius, DartboardGeometry.outerBullRadius, DartboardGeometry.tripleInnerRadius,
                       DartboardGeometry.tripleOuterRadius, DartboardGeometry.doubleInnerRadius, DartboardGeometry.doubleOuterRadius] {
            context.stroke(circle(center: center, radius: scoring * radius), with: .color(Theme.boardWire), lineWidth: 1)
        }
        for index in 0..<20 {
            let angle = Double(index) * DartboardGeometry.sectorAngle - DartboardGeometry.sectorAngle / 2
            var path = Path()
            path.move(to: point(center: center, radius: scoring * DartboardGeometry.outerBullRadius, degrees: angle))
            path.addLine(to: point(center: center, radius: scoring * DartboardGeometry.doubleOuterRadius, degrees: angle))
            context.stroke(path, with: .color(Theme.boardWire.opacity(0.85)), lineWidth: 1)
        }
    }

    private func bed(
        _ context: GraphicsContext,
        center: CGPoint,
        scoring: CGFloat,
        segment: Int,
        multiplier: DartMultiplier,
        inner: Double,
        outer: Double,
        start: Double,
        end: Double,
        color: Color,
        highest: Int
    ) {
        let path = wedge(center: center, inner: scoring * inner, outer: scoring * outer, start: start, end: end)
        context.fill(path, with: .color(color))
        let key = BedKey(segment: segment, multiplier: multiplier)
        let count = heatmap.count(segment: segment, multiplier: multiplier)
        if count > 0 {
            context.fill(path, with: .color(heatColor(count: count, highest: highest)))
            // Single counts sit in the larger outer single band. The inner single band gets the same tint.
            if multiplier != .single || outer == DartboardGeometry.doubleInnerRadius {
                let middle = (inner + outer) / 2
                let angle = (start + end) / 2
                let labelPoint = point(center: center, radius: scoring * middle, degrees: angle)
                // Doubles and trebles are thin rings, so the count is drawn large enough to read.
                let fontSize = multiplier == .single ? max(11, scoring * 0.08) : max(11, scoring * 0.062)
                drawCount(context, count: count, at: labelPoint, fontSize: fontSize)
            }
        }
        if selectedBed == key {
            context.stroke(path, with: .color(Theme.gold), lineWidth: 2.5)
        }
    }

    private func bullBed(_ context: GraphicsContext, center: CGPoint, radius: CGFloat, color: Color, bed: BedKey, highest: Int, fontSize: CGFloat) {
        let path = circle(center: center, radius: radius)
        context.fill(path, with: .color(color))
        let count = heatmap.count(segment: bed.segment, multiplier: bed.multiplier)
        if count > 0 {
            context.fill(path, with: .color(heatColor(count: count, highest: highest)))
            if bed.multiplier == .single {
                // Keep the outer bull count clear of the bullseye.
                drawCount(context, count: count, at: CGPoint(x: center.x, y: center.y - radius * 0.68), fontSize: fontSize)
            } else {
                drawCount(context, count: count, at: center, fontSize: fontSize)
            }
        }
        if selectedBed == bed {
            context.stroke(path, with: .color(Theme.gold), lineWidth: 2.5)
        }
    }

    private func drawCount(_ context: GraphicsContext, count: Int, at point: CGPoint, fontSize: CGFloat) {
        let font = Font.system(size: fontSize, weight: .heavy, design: .rounded)
        let label = "\(count)"
        let pad = CGSize(width: fontSize * (label.count > 1 ? 0.72 : 0.48), height: fontSize * 0.42)
        let badge = Path(roundedRect: CGRect(x: point.x - pad.width, y: point.y - pad.height, width: pad.width * 2, height: pad.height * 2), cornerRadius: pad.height)
        context.fill(badge, with: .color(Color.black.opacity(0.72)))
        context.draw(
            Text(label)
                .font(font)
                .foregroundColor(.white),
            at: point
        )
    }

    private func heatColor(count: Int, highest: Int) -> Color {
        let strength = Double(count) / Double(highest)
        return Color(red: 1.0, green: 0.45, blue: 0.05).opacity(0.35 + 0.6 * strength)
    }

    private func circle(center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private func wedge(center: CGPoint, inner: CGFloat, outer: CGFloat, start: Double, end: Double) -> Path {
        var path = Path()
        let steps = 8
        path.move(to: point(center: center, radius: outer, degrees: start))
        for step in 1...steps {
            path.addLine(to: point(center: center, radius: outer, degrees: start + (end - start) * Double(step) / Double(steps)))
        }
        for step in 0...steps {
            path.addLine(to: point(center: center, radius: inner, degrees: end - (end - start) * Double(step) / Double(steps)))
        }
        path.closeSubpath()
        return path
    }

    private func point(center: CGPoint, radius: CGFloat, degrees: Double) -> CGPoint {
        let radians = degrees * .pi / 180
        return CGPoint(x: center.x + radius * CGFloat(sin(radians)), y: center.y - radius * CGFloat(cos(radians)))
    }
}

private struct HeatmapLayout {
    let side: CGFloat
    var center: CGPoint { CGPoint(x: side / 2, y: side / 2) }
    var surroundRadius: CGFloat { side * 0.49 }
    var scoringRadius: CGFloat { side * 0.40 }
    var numberRadius: CGFloat { side * 0.455 }
}
