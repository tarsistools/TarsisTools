import SwiftUI
import AppKit
import AireCore

// MARK: - Gauge circular

struct MemoryGauge: View {
    let usedFraction: Double
    let severity: MemoryPressureLevel
    let accent: AccentOption
    var isWorking: Bool = false
    var progress: Double? = nil
    var size: CGFloat = 100

    private var fraction: Double {
        if isWorking {
            return min(max(progress ?? 0, 0), 1)
        }
        return min(max(usedFraction, 0), 1)
    }

    private var ringColors: [Color] {
        Theme.ringColors(severity: severity, accent: accent, working: isWorking)
    }

    var body: some View {
        let arcWidth = size * 0.042
        let arcPadding = size * 0.22
        let markerRadius = size * 0.28
        let angle = fraction * 2 * Double.pi - Double.pi / 2
        let markerX = CGFloat(cos(angle)) * markerRadius
        let markerY = CGFloat(sin(angle)) * markerRadius

        ZStack {
            // Bisel de latón cepillado.
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Theme.brassBright, Theme.brass, Theme.brass.opacity(0.55), Theme.brassBright],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Esfera de pergamino / noche.
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.surfaceRaised, Theme.surface],
                        center: .center,
                        startRadius: size * 0.04,
                        endRadius: size * 0.48
                    )
                )
                .padding(size * 0.055)

            Circle()
                .strokeBorder(Theme.brass.opacity(0.45), lineWidth: max(0.7, size * 0.008))
                .padding(size * 0.064)

            // Aguja de progreso: pista y arco de color.
            Circle()
                .stroke(Theme.track, style: StrokeStyle(lineWidth: arcWidth, lineCap: .round))
                .padding(arcPadding)

            Circle()
                .trim(from: 0, to: CGFloat(max(0.001, fraction)))
                .stroke(
                    LinearGradient(colors: ringColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: arcWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(arcPadding)
                .animation(.easeInOut(duration: 0.45), value: fraction)

            // Escala graduada del altímetro.
            Canvas { context, canvas in
                let width = canvas.width
                let center = CGPoint(x: width / 2, y: width / 2)
                let tickCount = width >= 130 ? 40 : 20
                let majorEvery = tickCount / 4
                for index in 0..<tickCount {
                    let value = Double(index) / Double(tickCount)
                    let theta = value * 2 * Double.pi - Double.pi / 2
                    let isMajor = index % majorEvery == 0
                    let outer = width * 0.418
                    let inner = width * (isMajor ? 0.348 : 0.382)
                    var tick = Path()
                    tick.move(to: CGPoint(x: center.x + CGFloat(cos(theta)) * inner, y: center.y + CGFloat(sin(theta)) * inner))
                    tick.addLine(to: CGPoint(x: center.x + CGFloat(cos(theta)) * outer, y: center.y + CGFloat(sin(theta)) * outer))
                    context.stroke(
                        tick,
                        with: .color(isMajor ? Theme.brass : Theme.textSecondary.opacity(0.55)),
                        style: StrokeStyle(lineWidth: isMajor ? max(1.2, width * 0.013) : max(0.7, width * 0.007), lineCap: .round)
                    )
                }
            }
            .frame(width: size, height: size)
            .allowsHitTesting(false)

            // Marcador de latón sobre el arco.
            Circle()
                .fill(Theme.paper)
                .frame(width: max(5.5, size * 0.058), height: max(5.5, size * 0.058))
                .overlay(Circle().strokeBorder(Theme.brass, lineWidth: max(1.1, size * 0.012)))
                .shadow(color: Color.black.opacity(0.28), radius: 1.6, x: 0, y: 1)
                .offset(x: markerX, y: markerY)
                .animation(.easeInOut(duration: 0.45), value: fraction)

            VStack(spacing: 0) {
                Text("\(Int((fraction * 100).rounded()))")
                    .font(.aireData(size * 0.225, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(isWorking ? L("releasing") : L("in use"))
                    .font(.aireLabel(size * 0.070, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.7)
                    .foregroundStyle(Theme.brass)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, size * 0.16)
        }
        .frame(width: size, height: size)
        .shadow(color: Color.black.opacity(0.22), radius: size * 0.055, x: 0, y: size * 0.03)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isWorking ? L("Cleanup progress") : L("Memory altimeter in use"))
        .accessibilityValue(L("%ld percent", Int((fraction * 100).rounded())))
    }
}

// MARK: - Desglose

struct MemorySegment: Identifiable {
    let id: String
    let label: String
    let value: UInt64
    let color: Color
}

func memorySegments(for snapshot: MemorySnapshot, accent: AccentOption) -> [MemorySegment] {
    [
        MemorySegment(id: "apps", label: L("Apps"), value: snapshot.app, color: accent.primary),
        MemorySegment(id: "wired", label: L("Wired"), value: snapshot.wired, color: Theme.segmentWired),
        MemorySegment(id: "compressed", label: L("Compressed"), value: snapshot.compressed, color: Theme.segmentCompressed),
        MemorySegment(id: "cached", label: L("Cache"), value: snapshot.cached, color: Theme.segmentCached),
        MemorySegment(id: "free", label: L("Free"), value: snapshot.free, color: Theme.segmentFree)
    ]
}

struct MemoryBreakdownBar: View {
    let snapshot: MemorySnapshot
    let accent: AccentOption
    var height: CGFloat = 10

    private var segments: [MemorySegment] {
        memorySegments(for: snapshot, accent: accent).filter { $0.value > 0 }
    }

    var body: some View {
        GeometryReader { geometry in
            let total = max(Double(snapshot.total), 1)
            let spacing: CGFloat = 2.5
            let gaps = spacing * CGFloat(max(0, segments.count - 1))
            let usable = max(0, geometry.size.width - gaps)
            HStack(alignment: .center, spacing: spacing) {
                ForEach(segments) { segment in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(segment.color)
                        .frame(width: max(2, usable * CGFloat(Double(segment.value) / total)))
                        .help("\(segment.label): \(MemoryFormat.bytes(segment.value)) · \(MemoryFormat.percent(Double(segment.value) / total))")
                }
            }
            .frame(width: geometry.size.width, alignment: .leading)
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Memory breakdown"))
        .accessibilityValue(L("Apps %@, wired %@, compressed %@, cache %@, free %@", MemoryFormat.bytes(snapshot.app), MemoryFormat.bytes(snapshot.wired), MemoryFormat.bytes(snapshot.compressed), MemoryFormat.bytes(snapshot.cached), MemoryFormat.bytes(snapshot.free)))
    }
}

struct SegmentLegend: View {
    let snapshot: MemorySnapshot
    let accent: AccentOption
    var columns: Int = 2
    var fontSize: CGFloat = 11

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: 130), spacing: 14, alignment: .leading), count: columns)
    }

    var body: some View {
        let total = max(Double(snapshot.total), 1)
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 7) {
            ForEach(memorySegments(for: snapshot, accent: accent)) { segment in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(segment.color)
                        .frame(width: 7, height: 7)
                    Text(segment.label)
                        .font(.aireBody(fontSize, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 3)
                    Text(MemoryFormat.bytes(segment.value))
                        .font(.aireData(fontSize, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Text("\(Int((Double(segment.value) / total * 100).rounded())) %")
                        .font(.aireData(fontSize - 1, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(width: 26, alignment: .trailing)
                }
                .help(L("%@: %@ of %@", segment.label, MemoryFormat.bytes(segment.value), MemoryFormat.bytes(snapshot.total)))
            }
        }
    }
}

// MARK: - Avisos de resultado y de apps inactivas

struct CleanupReportBanner: View {
    let report: CleanupReport
    var onDismiss: (() -> Void)? = nil
    /// En el panel emergente limitamos el texto para que nunca supere el alto de pantalla.
    var summaryLineLimit: Int? = nil

    private var tint: Color {
        report.hasWarning ? Theme.warning : Theme.success
    }

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(tint.opacity(0.14))
                    .frame(width: 22, height: 22)
                Image(systemName: report.hasWarning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(tint)
            }
            .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(report.title)
                    .font(.aireDisplay(11.5, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(report.summary)
                    .font(.aireBody(10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(1.5)
                    .lineLimit(summaryLineLimit)
                    .fixedSize(horizontal: false, vertical: summaryLineLimit == nil)
                    .help(report.summary)
            }
            Spacer(minLength: 4)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(width: 21, height: 21)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L("Dismiss result"))
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(tint.opacity(0.42), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.2), lineWidth: 0.6)
                .padding(3)
                .allowsHitTesting(false)
        )
        .accessibilityElement(children: .combine)
    }
}

struct InactiveAlertBanner: View {
    @EnvironmentObject private var model: AppModel
    let candidate: InactiveCandidate
    var compact: Bool = false

    private var isClosing: Bool {
        model.closingAppIDs.contains(candidate.key)
    }

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(Theme.brass.opacity(0.16))
                    .frame(width: 28, height: 28)
                    .overlay(Circle().strokeBorder(Theme.brass.opacity(0.45), lineWidth: 0.8))
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(Theme.brass)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(L("%@ is idle", candidate.name))
                    .font(.aireBody(11.8, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(L("Idle for %@ · Uses %@", MemoryFormat.duration(seconds: candidate.idleSeconds), MemoryFormat.bytes(candidate.footprint)))
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
            }
            Spacer(minLength: 4)
            HStack(spacing: 5) {
                Button(action: { Task { await model.closeInactiveCandidate() } }) {
                    Group {
                        if isClosing {
                            DecoSpinner(color: Theme.brassInk, lineWidth: 1.4)
                                .frame(width: 10, height: 10)
                        } else {
                            Text(L("Close"))
                                .font(.aireLabel(9.4, weight: .bold))
                                .textCase(.uppercase)
                                .tracking(0.6)
                        }
                    }
                    .foregroundStyle(Theme.brassInk)
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.brassBright))
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Theme.brass, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .disabled(isClosing)
                .help(L("Close %@ gracefully", candidate.name))

                Button(action: { model.ignoreInactiveCandidate() }) {
                    Text(L("Ignore"))
                        .font(.aireLabel(9.2, weight: .bold))
                        .textCase(.uppercase)
                        .tracking(0.5)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 8)
                        .frame(height: 25)
                        .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.surface.opacity(0.5)))
                        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Theme.borderStrong.opacity(0.6), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help(L("Don't alert about %@ again", candidate.name))
            }
            .fixedSize()
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Theme.brass.opacity(0.085))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.48), lineWidth: 1)
        )
    }
}

// MARK: - Fila de app

struct PopoverHogRow: View {
    @EnvironmentObject private var model: AppModel
    let app: MonitoredApp

    @State private var hovering = false

    private var isClosing: Bool {
        model.closingAppIDs.contains(app.id)
    }

    private var subtitle: String {
        if app.isSystemApp { return L("System · protected") }
        var parts: [String] = []
        if app.isActive {
            parts.append(L("Active"))
            if app.processCount > 1 { parts.append(L("%ld processes", app.processCount)) }
        } else if model.isPro, let idle = model.idleSeconds(for: app) {
            parts.append(MemoryFormat.inactivity(idle))
            if idle >= 60, app.processCount > 1 { parts.append(L("%ld proc.", app.processCount)) }
        } else {
            parts.append(L("In background"))
        }
        if model.isIgnored(app) { parts.append(L("Ignored")) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: app.icon)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                Text(app.name)
                    .font(.aireBody(12.2, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.aireBody(10, weight: .medium))
                    .foregroundStyle(model.isIgnored(app) ? Theme.textTertiary : Theme.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text(MemoryFormat.bytes(app.footprint))
                .font(.aireData(11, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .layoutPriority(1)

            trailingControl
                .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .frame(minHeight: 34)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(hovering ? Theme.hover.opacity(0.8) : Color.clear)
        )
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.1), value: hovering)
        .contextMenu { contextMenuContent }
    }

    @ViewBuilder
    private var trailingControl: some View {
        if isClosing {
            DecoSpinner(color: Theme.brass, lineWidth: 1.5)
                .frame(width: 12, height: 12)
        } else if app.isSystemApp {
            Image(systemName: "lock.fill")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .help(L("%@ is a system app and is protected", app.name))
        } else {
            Button(action: { Task { await model.closeApp(app) } }) {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(hovering ? Theme.oxblood : Theme.textTertiary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(hovering ? Theme.oxblood.opacity(0.11) : Color.clear))
                    .overlay(Circle().strokeBorder(Theme.border.opacity(hovering ? 0.8 : 0), lineWidth: 0.7))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L("Close %@", app.name))
            .accessibilityLabel(L("Close %@", app.name))
        }
    }

    @ViewBuilder
    private var contextMenuContent: some View {
        if !app.isSystemApp {
            Button(L("Close %@", app.name)) {
                Task { await model.closeApp(app) }
            }
            Button(L("Force Quit…")) {
                model.confirmForceClose(app)
            }
            Divider()
        }
        if model.isIgnored(app) {
            Button(L("Stop ignoring")) {
                model.setIgnored(app, false)
            }
        } else {
            Button(L("Ignore idle alerts")) {
                model.setIgnored(app, true)
            }
        }
    }
}

// MARK: - Gráfica de tendencia

struct MemoryChart: View {
    let samples: [MemorySnapshot]
    let accent: AccentOption

    var body: some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 1)
            let height = max(geometry.size.height, 1)
            let points = chartPoints(width: width, height: height)

            ZStack {
                ForEach([0.25, 0.5, 0.75], id: \.self) { level in
                    Path { path in
                        let y = height * (1 - CGFloat(level))
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                    .stroke(Theme.border.opacity(0.75), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                }

                if points.count >= 2 {
                    areaPath(points: points, width: width, height: height)
                        .fill(
                            LinearGradient(
                                colors: [accent.primary.opacity(0.30), accent.primary.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    linePath(points: points)
                        .stroke(
                            LinearGradient(
                                colors: [accent.secondary, accent.primary],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                        )
                    if let last = points.last {
                        Circle()
                            .fill(accent.primary)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                            .position(x: min(max(last.x, 5), width - 5), y: min(max(last.y, 5), height - 5))
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Memory usage chart"))
        .accessibilityValue(samples.last.map { L("%ld percent in use", $0.usedPercentRounded) } ?? L("No data"))
    }

    private func chartPoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        let values = samples.map { min(max($0.usedFraction, 0), 1) }
        guard !values.isEmpty else { return [] }
        if values.count == 1 {
            return [CGPoint(x: width, y: height * (1 - CGFloat(values[0])))]
        }
        let step = width / CGFloat(values.count - 1)
        return values.enumerated().map { index, value in
            CGPoint(x: CGFloat(index) * step, y: height * (1 - CGFloat(value)))
        }
    }

    private func linePath(points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        return path
    }

    private func areaPath(points: [CGPoint], width: CGFloat, height: CGFloat) -> Path {
        var path = linePath(points: points)
        guard let first = points.first, let last = points.last else { return path }
        path.addLine(to: CGPoint(x: last.x, y: height))
        path.addLine(to: CGPoint(x: first.x, y: height))
        path.closeSubpath()
        return path
    }
}
