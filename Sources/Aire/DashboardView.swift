import SwiftUI
import AppKit
import AireCore

enum DashboardTab: String, CaseIterable, Identifiable {
    case overview
    case apps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Resumen"
        case .apps: return "Apps"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "chart.bar.xaxis"
        case .apps: return "square.stack.3d.up.fill"
        }
    }
}

enum AppFilter: String, CaseIterable, Identifiable {
    case all
    case active
    case inactive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Todas"
        case .active: return "Activas"
        case .inactive: return "Inactivas"
        }
    }
}

enum AppSort: String, CaseIterable, Identifiable {
    case memory
    case name
    case idle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .memory: return "Mayor consumo"
        case .name: return "Nombre (A–Z)"
        case .idle: return "Más inactivas"
        }
    }
}

// MARK: - Torre de control

struct DashboardView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences
    @State private var tab: DashboardTab

    init(initialTab: DashboardTab = .overview) {
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        ZStack {
            Theme.background
            AviationBackdrop(intensity: 0.95)
            VStack(spacing: 0) {
                header
                Rectangle()
                    .fill(Theme.border)
                    .frame(height: 1)

                Group {
                    if tab == .overview {
                        OverviewTab()
                    } else {
                        AppsTab()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .bottom) {
            if let toast = model.toast {
                ToastView(toast: toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(30)
            }
        }
        .animation(.easeOut(duration: 0.22), value: model.toast)
    }

    private var header: some View {
        HStack(spacing: 10) {
            BrandMark(size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("Aire de TarsisTools")
                    .font(.aireDisplay(16.5, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("TORRE DE CONTROL · AERONÁUTICA DE MEMORIA")
                    .font(.aireLabel(7.5, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(Theme.brass)
                    .lineLimit(1)
            }

            Spacer(minLength: 10)

            if model.isPro {
                ProTag(text: "EDICIÓN PILOTO")
            } else {
                Button(action: { model.presentPaywall(.pilotEdition) }) {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 7.5, weight: .bold))
                        Text("PRO · \(FreeTierPolicy.priceLabel)")
                            .font(.aireLabel(8.6, weight: .bold))
                            .tracking(0.9)
                    }
                    .foregroundStyle(Theme.brassInk)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Theme.brassBright))
                }
                .buttonStyle(.plain)
                .help("Desbloquear la Edición Piloto por \(FreeTierPolicy.priceLabel), pago único")
            }

            HStack(spacing: 2) {
                ForEach(DashboardTab.allCases) { item in
                    Button(action: { withAnimation(.easeInOut(duration: 0.15)) { tab = item } }) {
                        HStack(spacing: 6) {
                            Image(systemName: item.icon)
                                .font(.system(size: 10, weight: .bold))
                            Text(item.title)
                                .font(.aireLabel(10, weight: .bold))
                                .textCase(.uppercase)
                                .tracking(0.8)
                        }
                        .foregroundStyle(tab == item ? Theme.textPrimary : Theme.textSecondary)
                        .padding(.horizontal, 13)
                        .frame(height: 29)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(tab == item ? Theme.surface : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(tab == item ? Theme.brass.opacity(0.65) : Color.clear, lineWidth: 0.9)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == item ? .isSelected : [])
                }
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.surfaceMuted.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))

            IconButton(systemImage: "arrow.clockwise", help: "Actualizar ahora", size: 30, action: { model.updateNow() })
            IconButton(systemImage: "gearshape", help: "Ajustes (⌘,)", size: 30, action: { model.openSettings() })
        }
        .padding(.horizontal, 20)
        .padding(.top, 13)
        .padding(.bottom, 11)
        .background(Theme.backgroundElevated.opacity(0.94))
    }
}

// MARK: - Resumen

private struct OverviewTab: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                heroCard

                if let report = model.lastCleanupReport {
                    CleanupReportBanner(report: report, onDismiss: { model.dismissReport() })
                }

                if let candidate = model.inactiveCandidate {
                    InactiveAlertBanner(candidate: candidate)
                }

                statsRow
                HStack(alignment: .top, spacing: 14) {
                    if model.isPro {
                        trendCard
                    } else {
                        LockedFlightLogCard()
                    }
                    compositionCard
                        .frame(width: 330)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Hero

    private var heroCard: some View {
        let snapshot = model.snapshot
        let busy = model.isBusy
        let active = model.activeCleanup

        return HStack(alignment: .center, spacing: 20) {
            MemoryGauge(
                usedFraction: snapshot.usedFraction,
                severity: model.severity,
                accent: prefs.accent,
                isWorking: busy,
                progress: active?.progress,
                size: 142
            )

            VStack(alignment: .leading, spacing: 4) {
                AireOverline(
                    text: active?.message ?? "Altímetro de memoria",
                    tint: busy ? prefs.accent.primary : Theme.brass,
                    size: 9
                )

                Text("MEMORIA DISPONIBLE")
                    .font(.aireLabel(9.2, weight: .bold))
                    .tracking(1.15)
                    .foregroundStyle(Theme.textSecondary)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(MemoryFormat.bytes(snapshot.available))
                        .font(.aireData(32, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("de \(MemoryFormat.bytes(snapshot.total))")
                        .font(.aireBody(12.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    StatusPill(severity: model.severity)
                    if model.isPro {
                        ProTag(text: "EDICIÓN PILOTO", outlined: true)
                    } else {
                        Text("PLAN GRATUITO · \(model.remainingFreeCleans) DE 3 LIBERACIONES HOY")
                            .font(.aireLabel(8.5, weight: .bold))
                            .tracking(0.8)
                            .foregroundStyle(model.canUseFreeQuickClean ? Theme.textSecondary : Theme.danger)
                    }
                    Text("\(snapshot.usedPercentRounded) % en uso · \(snapshot.availablePercentRounded) % libre")
                        .font(.aireBody(11.2, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(busy ? "Limpieza en curso" : model.insight.title)
                        .font(.aireEditorial(14, weight: .semibold))
                        .foregroundStyle(busy ? prefs.accent.primary : Theme.toneColor(model.insight.tone, accent: prefs.accent))
                    Text(busy ? "Puedes seguir usando tu Mac con normalidad. El progreso se muestra en el altímetro y en el botón." : model.insight.message)
                        .font(.aireEditorial(12.5))
                        .foregroundStyle(Theme.textSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 600, alignment: .leading)
                }
                .padding(.top, 2)

                HStack(spacing: 9) {
                    AirePrimaryButton(
                        title: busy ? (active?.kind == .deep ? "Optimizando" : "Liberando memoria") : "Liberar memoria",
                        systemImage: "sparkles",
                        isWorking: busy,
                        progress: active?.progress,
                        height: 38,
                        fontSize: 11.8,
                        action: { model.quickRefresh() }
                    )
                    .frame(width: 222)

                    AireSecondaryButton(
                        title: "Limpieza profunda",
                        systemImage: model.isPro ? "bolt.fill" : "lock.fill",
                        height: 38,
                        fontSize: 10.8,
                        horizontalPadding: 13,
                        action: { model.deepRefresh() }
                    )
                    .disabled(busy)
                    .opacity(busy ? 0.45 : 1)
                    .help(model.isPro ? "Cerrar apps inactivas y vaciar las cachés" : "Limpieza profunda · Edición Piloto")

                    if !model.isPro && !busy {
                        PilotUpgradeButton { model.presentPaywall(.pilotEdition) }
                    }
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .cardStyle(padding: 15, cornerRadius: 12)
    }

    // MARK: Estadísticas

    private var statsRow: some View {
        let snapshot = model.snapshot
        let total = max(Double(snapshot.total), 1)
        let swapValue = snapshot.swapTotal > 50_000_000 ? MemoryFormat.bytes(snapshot.swapUsed) : "En tierra"
        let swapDetail: String
        if snapshot.swapTotal > 50_000_000 {
            swapDetail = "de \(MemoryFormat.bytes(snapshot.swapTotal)) en disco"
        } else {
            swapDetail = "macOS no está usando swap"
        }
        return HStack(spacing: 14) {
            StatCard(
                systemImage: "internaldrive.fill",
                title: "Swap",
                overline: "Red de seguridad",
                value: swapValue,
                detail: swapDetail,
                tint: Theme.segmentWired,
                progress: snapshot.swapTotal > 50_000_000 ? snapshot.swapFraction : nil
            )
            StatCard(
                systemImage: "rectangle.compress.vertical",
                title: "Memoria comprimida",
                overline: "Carga comprimida",
                value: MemoryFormat.bytes(snapshot.compressed),
                detail: "\(Int((Double(snapshot.compressed) / total * 100).rounded())) % de la RAM está comprimida",
                tint: Theme.segmentCompressed,
                progress: Double(snapshot.compressed) / total
            )
            StatCard(
                systemImage: "externaldrive.fill",
                title: "Archivos en caché",
                overline: "Bodega de archivos",
                value: MemoryFormat.bytes(snapshot.cached),
                detail: "Se libera automáticamente si hace falta",
                tint: Theme.segmentCached,
                progress: Double(snapshot.cached) / total
            )
        }
    }

    // MARK: Bitácora (Pro)

    private var trendCard: some View {
        let span: TimeInterval = {
            guard let first = model.history.first, let last = model.history.last, model.history.count >= 2 else { return 0 }
            return max(0, last.timestamp.timeIntervalSince(first.timestamp))
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    AireOverline(text: "Bitácora de vuelo", size: 8)
                    Text("Tendencia de uso")
                        .font(.aireDisplay(13, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(span > 0 ? "Últimos \(MemoryFormat.duration(seconds: span))" : "Recopilando datos…")
                        .font(.aireBody(10.5, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
                Spacer()
                HStack(spacing: 12) {
                    LegendDot(color: prefs.accent.primary, label: "En uso")
                    LegendDot(color: Theme.borderStrong, label: "Disponible")
                }
            }

            HStack(alignment: .top, spacing: 7) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("100 %")
                    Spacer(minLength: 0)
                    Text("50 %")
                    Spacer(minLength: 0)
                    Text("0 %")
                }
                .font(.aireBody(9.2, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .frame(width: 32, height: 108, alignment: .leading)
                .padding(.top, 1)

                MemoryChart(samples: model.history, accent: prefs.accent)
                    .frame(height: 108)
            }
            .padding(.top, 2)

            HStack {
                Text(span > 0 ? "Hace \(MemoryFormat.duration(seconds: span))" : "")
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                Spacer()
                Text("\(model.snapshot.usedPercentRounded) % usado ahora")
                    .font(.aireData(10.2, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("Ahora")
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .cardStyle(padding: 15)
        .frame(minHeight: 238, alignment: .top)
    }

    // MARK: Composición

    private var compositionCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            AireOverline(text: "Composición de la RAM", size: 8)
            Text("Carga a bordo")
                .font(.aireDisplay(13, weight: .bold))
                .foregroundStyle(Theme.textPrimary)

            HStack {
                Text("Total físico")
                    .font(.aireBody(11.2, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(MemoryFormat.bytes(model.snapshot.total))
                    .font(.aireData(11.2, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }

            MemoryBreakdownBar(snapshot: model.snapshot, accent: prefs.accent, height: 12)
                .padding(.vertical, 2)

            SegmentLegend(snapshot: model.snapshot, accent: prefs.accent, columns: 1, fontSize: 11.2)

            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .cardStyle(padding: 15)
        .frame(minHeight: 238, alignment: .top)
    }
}

/// Tarjeta de la bitácora bloqueada para el plan gratuito.
private struct LockedFlightLogCard: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    AireOverline(text: "Bitácora de vuelo", size: 8)
                    Text("Tendencia de uso")
                        .font(.aireDisplay(13, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                ProTag(text: "PRO")
            }

            ZStack {
                VStack(spacing: 16) {
                    ForEach(0..<4, id: \.self) { _ in
                        Rectangle()
                            .fill(Theme.border.opacity(0.55))
                            .frame(height: 0.7)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 18)

                VStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(Theme.brass.opacity(0.14))
                            .frame(width: 38, height: 38)
                            .overlay(Circle().strokeBorder(Theme.brass.opacity(0.45), lineWidth: 0.8))
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.brass)
                    }
                    Text("Función de la Edición Piloto")
                        .font(.aireLabel(10, weight: .bold))
                        .textCase(.uppercase)
                        .tracking(0.9)
                        .foregroundStyle(Theme.textPrimary)
                    Text("La gráfica de tendencia y las estadísticas ampliadas están reservadas a los pilotos.")
                        .font(.aireBody(10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(1.6)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 330)
                    AirePrimaryButton(
                        title: "Desbloquear bitácora · \(FreeTierPolicy.priceLabel)",
                        systemImage: "ticket.fill",
                        height: 33,
                        fontSize: 10.3,
                        action: { model.presentPaywall(.historyChart) }
                    )
                    .frame(width: 264)
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 130)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Theme.surfaceMuted.opacity(0.42))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Theme.brass.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
        }
        .cardStyle(padding: 15)
        .frame(minHeight: 238, alignment: .top)
    }
}

private struct LegendDot: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.aireBody(10.2, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

private struct StatCard: View {
    let systemImage: String
    let title: String
    let overline: String
    let value: String
    let detail: String
    let tint: Color
    let progress: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 25, height: 25)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(tint.opacity(0.13)))
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(tint.opacity(0.35), lineWidth: 0.7))
                VStack(alignment: .leading, spacing: 0) {
                    Text(overline.uppercased())
                        .font(.aireLabel(7.2, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(Theme.textTertiary)
                    Text(title)
                        .font(.aireBody(12, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
            }

            Text(value)
                .font(.aireData(21, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            if let progress {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track)
                        Capsule()
                            .fill(tint)
                            .frame(width: max(3, geometry.size.width * CGFloat(min(max(progress, 0), 1))))
                    }
                }
                .frame(height: 4)
            } else {
                Capsule()
                    .fill(Theme.track)
                    .frame(height: 4)
            }

            Text(detail)
                .font(.aireBody(10.6, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle(padding: 12, cornerRadius: 11)
    }
}

// MARK: - Apps

private struct AppsTab: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    @State private var searchText = ""
    @State private var filter: AppFilter = .all
    @State private var sort: AppSort = .memory
    @State private var hoveredID: String?

    /// Si la licencia Pro deja de estar activa, el filtro de inactivas vuelve a «Todas».
    private var activeFilter: AppFilter {
        filter == .inactive && !model.isPro ? .all : filter
    }

    private var inactiveApps: [MonitoredApp] {
        model.apps.filter { !$0.isActive && !$0.isSystemApp }
    }

    private var filteredApps: [MonitoredApp] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = model.apps.filter { app in
            if !query.isEmpty {
                let matchesName = app.name.localizedCaseInsensitiveContains(query)
                let matchesBundle = (app.bundleIdentifier ?? "").localizedCaseInsensitiveContains(query)
                guard matchesName || matchesBundle else { return false }
            }
            switch activeFilter {
            case .all:
                return true
            case .active:
                return app.isActive
            case .inactive:
                return !app.isActive && !app.isSystemApp
            }
        }

        switch sort {
        case .memory:
            return filtered
        case .name:
            return filtered.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .idle:
            return filtered.sorted { lhs, rhs in
                let left = model.idleSeconds(for: lhs) ?? -1
                let right = model.idleSeconds(for: rhs) ?? -1
                if left != right { return left > right }
                return lhs.footprint > rhs.footprint
            }
        }
    }

    private var totalFilteredFootprint: UInt64 {
        filteredApps.reduce(UInt64(0)) { $0 + $1.footprint }
    }

    private var maxFilteredFootprint: UInt64 {
        filteredApps.map(\.footprint).max() ?? 1
    }

    var body: some View {
        VStack(spacing: 10) {
            filterBar
            summaryRow
            tableHeader
            tableCard
        }
        .padding(20)
    }

    // MARK: Filtros

    private var filterBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.brass)
                TextField("Buscar por nombre o identificador…", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.aireBody(12.2, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help("Limpiar búsqueda")
                }
            }
            .padding(.horizontal, 10)
            .frame(width: 252, height: 34)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.borderStrong.opacity(0.65), lineWidth: 1))

            HStack(spacing: 4) {
                ForEach(AppFilter.allCases) { item in
                    filterChip(item)
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Text("ORDENAR")
                    .font(.aireLabel(8.3, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(Theme.textTertiary)
                Picker("", selection: $sort) {
                    ForEach(AppSort.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 156)
            }
        }
    }

    private func filterChip(_ item: AppFilter) -> some View {
        let locked = item == .inactive && !model.isPro
        let selected = activeFilter == item
        let count: Int
        switch item {
        case .all: count = model.apps.count
        case .active: count = model.apps.filter(\.isActive).count
        case .inactive: count = inactiveApps.count
        }
        return Button(action: {
            if locked {
                model.presentPaywall(.inactiveAlerts)
            } else {
                filter = item
            }
        }) {
            HStack(spacing: 5) {
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 7.5, weight: .bold))
                }
                Text(item.title)
                    .font(.aireLabel(9.6, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.6)
                if locked {
                    ProTag(text: "PRO")
                } else {
                    Text("\(count)")
                        .font(.aireData(9.3, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(RoundedRectangle(cornerRadius: 3, style: .continuous).fill(selected ? Theme.brass.opacity(0.24) : Theme.surfaceMuted))
                }
            }
            .foregroundStyle(locked ? Theme.brass : (selected ? Theme.textPrimary : Theme.textSecondary))
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(selected ? Theme.brass.opacity(0.14) : Theme.surface.opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(selected ? Theme.brass.opacity(0.7) : Theme.border, lineWidth: selected ? 1.1 : 0.9)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Resumen y cabecera

    private var summaryRow: some View {
        let inactiveFootprint = inactiveApps.reduce(UInt64(0)) { $0 + $1.footprint }
        return HStack(spacing: 8) {
            Text("\(filteredApps.count) de \(model.apps.count) apps · \(MemoryFormat.bytes(totalFilteredFootprint)) en memoria")
                .font(.aireBody(11.2, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            Spacer()

            if model.isPro, !inactiveApps.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(inactiveApps.count) \(inactiveApps.count == 1 ? "inactiva" : "inactivas") · \(MemoryFormat.bytes(inactiveFootprint))")
                        .font(.aireLabel(8.8, weight: .bold))
                        .tracking(0.5)
                        .textCase(.uppercase)
                }
                .foregroundStyle(Theme.brass)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Theme.brass.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Theme.brass.opacity(0.4), lineWidth: 0.8))
                .help("Apps inactivas de usuario. Las apps del sistema no se incluyen.")
            }

            if let lastScan = model.lastAppsScan {
                Text(appsUpdateLabel(since: lastScan))
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.horizontal, 2)
    }

    private func appsUpdateLabel(since date: Date) -> String {
        let seconds = max(0, Int(Date().timeIntervalSince(date).rounded()))
        return seconds < 2 ? "Apps al día" : "Apps actualizadas hace \(seconds) s"
    }

    private var tableHeader: some View {
        HStack(spacing: 12) {
            Text("App").frame(maxWidth: .infinity, alignment: .leading)
            Text("Estado").frame(width: 136, alignment: .leading)
            Text("Memoria").frame(width: 86, alignment: .trailing)
            Text("Peso relativo").frame(width: 110, alignment: .leading)
            Text("Acciones").frame(width: 120, alignment: .trailing)
        }
        .font(.aireLabel(8.2, weight: .bold))
        .textCase(.uppercase)
        .tracking(0.95)
        .foregroundStyle(Theme.textTertiary)
        .padding(.horizontal, 14)
        .padding(.top, 2)
    }

    @ViewBuilder
    private var tableCard: some View {
        let apps = filteredApps
        Group {
            if apps.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(apps.enumerated()), id: \.element.id) { index, app in
                            AppTableRow(
                                app: app,
                                maxFootprint: maxFilteredFootprint,
                                totalMemory: model.snapshot.total,
                                isHovered: hoveredID == app.id
                            )
                            .onHover { hovering in
                                if hovering {
                                    hoveredID = app.id
                                } else if hoveredID == app.id {
                                    hoveredID = nil
                                }
                            }
                            if index < apps.count - 1 {
                                Rectangle()
                                    .fill(Theme.border.opacity(0.6))
                                    .frame(height: 0.8)
                                    .padding(.horizontal, 14)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.automatic)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.surface))
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Theme.border, lineWidth: 1.1))
        .overlay(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.3), lineWidth: 0.6)
                .padding(3.5)
                .allowsHitTesting(false)
        )
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: model.apps.isEmpty ? "square.stack.3d.up.slash" : "magnifyingglass")
                .font(.system(size: 27, weight: .medium))
                .foregroundStyle(Theme.brass)
            Text(model.apps.isEmpty ? "Aún no hay apps registradas" : "Sin resultados en el manifiesto")
                .font(.aireDisplay(15, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            Text(model.apps.isEmpty ? "El copiloto está leyendo las apps abiertas. En unos segundos aparecerán aquí." : "Prueba con otro nombre o cambia el filtro.")
                .font(.aireEditorial(12))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(30)
    }
}

private struct AppTableRow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    let app: MonitoredApp
    let maxFootprint: UInt64
    let totalMemory: UInt64
    let isHovered: Bool

    private var isClosing: Bool {
        model.closingAppIDs.contains(app.id)
    }

    private var isIgnored: Bool {
        model.isIgnored(app)
    }

    var body: some View {
        HStack(spacing: 12) {
            appIdentity
                .frame(maxWidth: .infinity, alignment: .leading)

            statusBadge
                .frame(width: 136, alignment: .leading)

            Text(MemoryFormat.bytes(app.footprint))
                .font(.aireData(12, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 86, alignment: .trailing)
                .lineLimit(1)

            weightColumn
                .frame(width: 110, alignment: .leading)

            actions
                .frame(width: 120, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .frame(height: 54)
        .background(isHovered ? Theme.hover.opacity(0.65) : Color.clear)
        .contentShape(Rectangle())
        .contextMenu { contextMenuContent }
    }

    private var appIdentity: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 31, height: 31)

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 6) {
                    Text(app.name)
                        .font(.aireBody(12.8, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    if isIgnored {
                        ProTag(text: "IGNORADA", outlined: true)
                    }
                }
                Text(app.bundleIdentifier ?? "PID \(app.pid)")
                    .font(.aireBody(10.2, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        if app.isSystemApp {
            badge(text: "Sistema", icon: "lock.fill", tint: Theme.textSecondary)
        } else if app.isActive {
            badge(text: "Activa", icon: "circle.fill", tint: Theme.success)
        } else if model.isPro, let idle = model.idleSeconds(for: app) {
            badge(text: "Inactiva · \(MemoryFormat.duration(seconds: idle))", icon: "moon.fill", tint: Theme.warning)
        } else {
            badge(text: "En segundo plano", icon: "circle.fill", tint: Theme.textTertiary)
        }
    }

    private func badge(text: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 7.5, weight: .bold))
            Text(text)
                .font(.aireLabel(9.2, weight: .bold))
                .textCase(.uppercase)
                .tracking(0.45)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(tint.opacity(0.11)))
        .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(tint.opacity(0.3), lineWidth: 0.7))
        .fixedSize(horizontal: true, vertical: false)
    }

    private var weightColumn: some View {
        let ratio = maxFootprint > 0 ? min(1, Double(app.footprint) / Double(maxFootprint)) : 0
        let share = totalMemory > 0 ? Double(app.footprint) / Double(totalMemory) * 100 : 0
        return VStack(alignment: .leading, spacing: 3) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.track)
                    Capsule()
                        .fill(prefs.accent.gradient)
                        .frame(width: max(3, geometry.size.width * CGFloat(ratio)))
                }
            }
            .frame(height: 5)

            Text("\(Int(share.rounded())) % de la RAM")
                .font(.aireBody(9.2, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var actions: some View {
        if app.isSystemApp {
            HStack(spacing: 4) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("Protegida")
                    .font(.aireLabel(8.7, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.5)
            }
            .foregroundStyle(Theme.textTertiary)
        } else if isClosing {
            HStack(spacing: 6) {
                DecoSpinner(color: Theme.brass, lineWidth: 1.5)
                    .frame(width: 12, height: 12)
                Text("Cerrando…")
                    .font(.aireBody(10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        } else {
            HStack(spacing: 4) {
                AireSecondaryButton(
                    title: "Cerrar",
                    height: 27,
                    fontSize: 9.2,
                    horizontalPadding: 9,
                    action: { Task { await model.closeApp(app) } }
                )
                .help("Cerrar \(app.name) de forma ordenada")

                Menu {
                    Button("Forzar cierre…", role: .destructive) {
                        model.confirmForceClose(app)
                    }
                    Divider()
                    if isIgnored {
                        Button("Dejar de ignorar") {
                            model.setIgnored(app, false)
                        }
                    } else {
                        Button("Ignorar avisos de inactividad") {
                            model.setIgnored(app, true)
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 25, height: 27)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Más acciones para \(app.name)")
            }
        }
    }

    @ViewBuilder
    private var contextMenuContent: some View {
        if app.isSystemApp {
            Text("\(app.name) es una app del sistema protegida")
        } else {
            Button("Cerrar \(app.name)") {
                Task { await model.closeApp(app) }
            }
            Button("Forzar cierre…") {
                model.confirmForceClose(app)
            }
            Divider()
            if isIgnored {
                Button("Dejar de ignorar") {
                    model.setIgnored(app, false)
                }
            } else {
                Button("Ignorar avisos de inactividad") {
                    model.setIgnored(app, true)
                }
            }
        }
    }
}
