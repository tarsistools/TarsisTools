import SwiftUI
import AppKit
import AireCore

struct PopoverView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    var body: some View {
        Group {
            if prefs.compactMode {
                CompactPopoverView()
            } else {
                DetailedPopoverView()
            }
        }
        .background(PopoverBackground(accent: prefs.accent))
        .overlay(alignment: .bottom) {
            if let toast = model.toast {
                ToastView(toast: toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(20)
            }
        }
        .animation(.easeOut(duration: 0.22), value: model.toast)
        .animation(.easeInOut(duration: 0.2), value: prefs.compactMode)
    }
}

struct PopoverBackground: View {
    let accent: AccentOption

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background
            AviationBackdrop(intensity: 0.85)
            LinearGradient(
                colors: [Theme.brass.opacity(0.13), Theme.oxblood.opacity(0.045), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 190)
        }
    }
}

/// Sello de la Edición Piloto en la cabecera: si no hay licencia, abre el boleto de compra.
struct HeaderProButton: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        if model.isPro {
            ProTag(text: "PILOTO")
        } else {
            Button(action: { model.presentPaywall(.pilotEdition) }) {
                HStack(spacing: 3.5) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 7, weight: .bold))
                    Text("PRO")
                        .font(.aireLabel(8.5, weight: .bold))
                        .tracking(1.1)
                }
                .foregroundStyle(Theme.brassInk)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Theme.brassBright))
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Theme.brass.opacity(0.7), lineWidth: 0.7))
            }
            .buttonStyle(.plain)
            .help("Edición Piloto: \(FreeTierPolicy.priceLabel) · pago único")
            .accessibilityLabel("Desbloquear Edición Piloto")
        }
    }
}

/// Botón de mejora del plan gratuito, con forma de billete de latón.
struct PilotUpgradeButton: View {
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "ticket.fill")
                    .font(.system(size: 8, weight: .bold))
                Text("Hazte piloto · \(FreeTierPolicy.priceLabel)")
                    .font(.aireLabel(8.6, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.5)
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.brassInk)
            .padding(.horizontal, 7.5)
            .frame(height: 23)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(hovering ? Theme.brassBright : Theme.brass)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Theme.brassBright.opacity(0.85), lineWidth: 0.7)
            )
            .shadow(color: Color.black.opacity(hovering ? 0.22 : 0.12), radius: 2.5, x: 0, y: 1.5)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help("Desbloquea la Edición Piloto por \(FreeTierPolicy.priceLabel), pago único")
    }
}

// MARK: - Vista detallada

struct DetailedPopoverView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    private var busy: Bool { model.isBusy }
    private var active: ActiveCleanup? { model.activeCleanup }

    /// Cuando hay un aviso visible (resultado o app inactiva) mostramos tres apps
    /// en lugar de cuatro para que el panel quepa cómodamente en pantallas de 768 px.
    private var hasBanner: Bool {
        model.lastCleanupReport != nil || model.inactiveCandidate != nil
    }

    private var hogLimit: Int {
        hasBanner ? 3 : 4
    }

    var body: some View {
        VStack(spacing: 8) {
            header
            heroCard

            if let report = model.lastCleanupReport {
                CleanupReportBanner(report: report, onDismiss: { model.dismissReport() }, summaryLineLimit: 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else if let candidate = model.inactiveCandidate {
                InactiveAlertBanner(candidate: candidate)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            breakdownCard
            hogsCard
            footer
        }
        .padding(11)
        .frame(width: 396)
        .animation(.easeInOut(duration: 0.22), value: model.lastCleanupReport)
        .animation(.easeInOut(duration: 0.22), value: model.inactiveCandidate)
    }

    private var header: some View {
        HStack(spacing: 8) {
            BrandMark(size: 30)
            VStack(alignment: .leading, spacing: 0.5) {
                Text("Aire de TarsisTools")
                    .font(.aireDisplay(14.5, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Text("AERONÁUTICA DE MEMORIA")
                    .font(.aireLabel(7.4, weight: .bold))
                    .tracking(1.25)
                    .foregroundStyle(Theme.brass)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            HeaderProButton()

            IconButton(
                systemImage: "rectangle.compress.vertical",
                help: "Modo compacto (Edición Piloto)",
                size: 27,
                action: {
                    if model.isPro {
                        withAnimation(.easeInOut(duration: 0.18)) { prefs.compactMode = true }
                    } else {
                        model.presentPaywall(.compactMode)
                    }
                }
            )
            IconButton(
                systemImage: "gearshape",
                help: "Ajustes (⌘,)",
                size: 27,
                action: { model.openSettings() }
            )
        }
        .padding(.horizontal, 2)
    }

    private var heroCard: some View {
        VStack(spacing: 9) {
            HStack(alignment: .center, spacing: 13) {
                MemoryGauge(
                    usedFraction: model.snapshot.usedFraction,
                    severity: model.severity,
                    accent: prefs.accent,
                    isWorking: busy,
                    progress: active?.progress,
                    size: 108
                )

                VStack(alignment: .leading, spacing: 2) {
                    AireOverline(
                        text: active?.message ?? "Altímetro de memoria",
                        tint: busy ? prefs.accent.primary : Theme.brass,
                        size: 8.1
                    )

                    Text("MEMORIA DISPONIBLE")
                        .font(.aireLabel(8.8, weight: .bold))
                        .tracking(1.05)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, 1)

                    Text(MemoryFormat.bytes(model.snapshot.available))
                        .font(.aireData(29, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text("de \(MemoryFormat.bytes(model.snapshot.total)) · \(model.snapshot.availablePercentRounded) % libre")
                        .font(.aireBody(10.6, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 6) {
                        StatusPill(severity: model.severity)
                        if model.isPro {
                            ProTag(text: "PILOTO", outlined: true)
                        }
                    }
                    .padding(.top, 3)

                    Text(busy ? "Puedes seguir usando tu Mac con normalidad." : model.insight.message)
                        .font(.aireEditorial(11.4))
                        .foregroundStyle(Theme.textSecondary)
                        .lineSpacing(1.4)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 1.5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 7) {
                AirePrimaryButton(
                    title: busy ? primaryBusyLabel : "Liberar memoria",
                    systemImage: "sparkles",
                    isWorking: busy,
                    progress: active?.progress,
                    height: 36,
                    fontSize: 11.3,
                    action: { model.quickRefresh() }
                )
                AireSecondaryButton(
                    title: "Profunda",
                    systemImage: model.isPro ? "bolt.fill" : "lock.fill",
                    height: 36,
                    fontSize: 10.6,
                    horizontalPadding: 10,
                    action: { model.deepRefresh() }
                )
                .help(model.isPro ? "Cerrar apps inactivas y vaciar las cachés del sistema" : "Limpieza profunda · Edición Piloto")
            }
        }
        .cardStyle(padding: 11, cornerRadius: 12)
    }

    private var primaryBusyLabel: String {
        active?.kind == .deep ? "Optimizando" : "Liberando memoria"
    }

    private var breakdownCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 1) {
                    AireOverline(text: "Carga a bordo", size: 7.6)
                    Text("Desglose de memoria")
                        .font(.aireDisplay(12.2, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                Text("TOTAL \(MemoryFormat.bytes(model.snapshot.total))")
                    .font(.aireLabel(8.4, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.bottom, 1)
            }
            MemoryBreakdownBar(snapshot: model.snapshot, accent: prefs.accent, height: 10)
            SegmentLegend(snapshot: model.snapshot, accent: prefs.accent, fontSize: 10.5)
        }
        .cardStyle(padding: 10, cornerRadius: 11)
    }

    private var hogsCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 1) {
                    AireOverline(text: "Registro de a bordo", size: 7.6)
                    Text("Apps con más memoria")
                        .font(.aireDisplay(12.2, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                Text(appsCountLabel.uppercased())
                    .font(.aireLabel(8.4, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.bottom, 1)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 4)

            if model.apps.isEmpty {
                HStack(spacing: 8) {
                    DecoSpinner(color: Theme.brass, lineWidth: 1.5)
                        .frame(width: 13, height: 13)
                    Text("Leyendo las apps abiertas…")
                        .font(.aireBody(11.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
                .frame(height: 60)
            } else {
                ForEach(Array(model.apps.prefix(hogLimit))) { app in
                    PopoverHogRow(app: app)
                }
                DividerLine()
                    .padding(.horizontal, 4)
                    .padding(.vertical, 3)
                PopoverLinkButton(
                    title: model.apps.count > hogLimit ? "Ver todas las apps (\(model.apps.count))" : "Abrir torre de control",
                    action: { model.openDashboard() }
                )
            }
        }
        .cardStyle(padding: 9, cornerRadius: 11)
    }

    private var appsCountLabel: String {
        let count = model.apps.count
        return count == 1 ? "1 abierta" : "\(count) abiertas"
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(busy ? Theme.warning : Theme.success)
                .frame(width: 5, height: 5)
            Text(busy ? "Limpiando memoria…" : MemoryFormat.relativeUpdate(seconds: Date().timeIntervalSince(model.snapshot.timestamp)))
                .font(.aireBody(10, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if model.isPro {
                ProTag(text: "PILOTO", outlined: true)
            } else {
                Text("Gratis · \(model.remainingFreeCleans)/3 hoy")
                    .font(.aireBody(9.6, weight: .semibold))
                    .foregroundStyle(model.canUseFreeQuickClean ? Theme.textSecondary : Theme.danger)
                    .lineLimit(1)
                    .help("El plan gratuito incluye 3 liberaciones rápidas de caché al día. La cuota se reinicia a medianoche.")
                PilotUpgradeButton { model.presentPaywall(.pilotEdition) }
            }

            Button(action: { model.updateNow() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.surface.opacity(0.6)))
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Theme.border, lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Leer memoria y apps ahora")
            .accessibilityLabel("Actualizar lectura")
        }
        .padding(.horizontal, 4)
        .padding(.top, 1)
    }
}

struct PopoverLinkButton: View {
    @EnvironmentObject private var prefs: Preferences
    let title: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.aireLabel(10, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.8)
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 8.5, weight: .bold))
            }
            .foregroundStyle(hovering ? Theme.brass : prefs.accent.primary)
            .padding(.horizontal, 6)
            .frame(height: 24)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hovering ? Theme.brass.opacity(0.10) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.1), value: hovering)
    }
}

// MARK: - Vista compacta

struct CompactPopoverView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var prefs: Preferences

    private var busy: Bool { model.isBusy }
    private var active: ActiveCleanup? { model.activeCleanup }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                BrandMark(size: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Aire de TarsisTools")
                        .font(.aireDisplay(13.2, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Text("AERONÁUTICA DE MEMORIA")
                        .font(.aireLabel(6.0, weight: .bold))
                        .tracking(0.82)
                        .foregroundStyle(Theme.brass)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                HeaderProButton()
                IconButton(
                    systemImage: "rectangle.expand.vertical",
                    help: "Vista detallada",
                    size: 25,
                    action: {
                        if model.isPro {
                            withAnimation(.easeInOut(duration: 0.18)) { prefs.compactMode = false }
                        } else {
                            model.presentPaywall(.compactMode)
                        }
                    }
                )
                IconButton(
                    systemImage: "gearshape",
                    help: "Ajustes (⌘,)",
                    size: 25,
                    action: { model.openSettings() }
                )
            }

            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    MemoryGauge(
                        usedFraction: model.snapshot.usedFraction,
                        severity: model.severity,
                        accent: prefs.accent,
                        isWorking: busy,
                        progress: active?.progress,
                        size: 82
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        AireOverline(
                            text: active?.message ?? "Altímetro de memoria",
                            tint: busy ? prefs.accent.primary : Theme.brass,
                            size: 7.5
                        )
                        Text("DISPONIBLE")
                            .font(.aireLabel(8.2, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(Theme.textSecondary)
                        Text(MemoryFormat.bytes(model.snapshot.available))
                            .font(.aireData(24, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                        Text("de \(MemoryFormat.bytes(model.snapshot.total)) · \(model.snapshot.availablePercentRounded) % libre")
                            .font(.aireBody(10, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        StatusPill(severity: model.severity)
                            .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                }

                AirePrimaryButton(
                    title: busy ? (active?.kind == .deep ? "Optimizando" : "Liberando memoria") : "Liberar memoria",
                    systemImage: "sparkles",
                    isWorking: busy,
                    progress: active?.progress,
                    height: 35,
                    fontSize: 11.2,
                    action: { model.quickRefresh() }
                )

                if !model.isPro {
                    HStack(spacing: 6) {
                        Text("Gratis · \(model.remainingFreeCleans)/3 hoy")
                            .font(.aireBody(9.6, weight: .semibold))
                            .foregroundStyle(model.canUseFreeQuickClean ? Theme.textSecondary : Theme.danger)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        PilotUpgradeButton { model.presentPaywall(.pilotEdition) }
                    }
                }
            }
            .cardStyle(padding: 11, cornerRadius: 12)

            if let report = model.lastCleanupReport {
                CleanupReportBanner(report: report, onDismiss: { model.dismissReport() }, summaryLineLimit: 2)
                    .transition(.opacity)
            }

            if let top = model.apps.first {
                HStack(spacing: 7) {
                    Image(nsImage: top.icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 18, height: 18)
                    Text("Mayor uso: \(top.name)")
                        .font(.aireBody(10.2, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(MemoryFormat.bytes(top.footprint))
                        .font(.aireData(10.2, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                .padding(.horizontal, 4)
                .help(model.insight.message)
            }
        }
        .padding(11)
        .frame(width: 312)
        .animation(.easeInOut(duration: 0.2), value: model.lastCleanupReport)
    }
}
