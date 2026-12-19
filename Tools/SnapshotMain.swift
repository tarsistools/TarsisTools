import AppKit
import SwiftUI
import AireCore

// Herramienta de desarrollo: renderiza las vistas de Aire a PNG sin depender
// de una captura de pantalla del sistema. Se compila con -D AIRE_SNAPSHOTS.
//
// Uso: SnapshotTool <directorio-de-salida>

@main
struct SnapshotTool {
    @MainActor
    static let demoLicense = LicenseInfo(
        email: "piloto@tarsistools.dev",
        status: "granted",
        activationID: "A1B2C3D4-0000-0000-0000-000000000000",
        lastValidatedAt: Date()
    )

    @MainActor
    static func main() {
        let args = CommandLine.arguments
        let outPath = args.count > 1 ? args[1] : "/private/tmp/aire-snapshots"
        let outDir = URL(fileURLWithPath: outPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let suite = "aire.snapshot.tool"
        guard let defaults = UserDefaults(suiteName: suite) else { exit(1) }
        defaults.removePersistentDomain(forName: suite)
        let prefs = Preferences(defaults: defaults)
        let languageCode = ProcessInfo.processInfo.environment["AIRE_SNAPSHOT_LANG"] ?? "en"
        let snapshotLanguage = AppLanguage(rawValue: languageCode) ?? .en
        prefs.language = snapshotLanguage == .system ? .en : snapshotLanguage
        L10n.language = prefs.language

        // MARK: Popover · plan gratuito (día pergamino)

        var model = makeFreeModel(prefs: prefs, cleansUsed: 1)
        capture(PopoverView(), width: 396, name: "01-popover-free-light", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)

        // MARK: Popover · Edición Piloto (día y noche)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light)
        capture(PopoverView(), width: 396, name: "02-popover-pro-light", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)

        model = makeProModel(prefs: prefs, accent: .cielo, appearance: .dark)
        capture(PopoverView(), width: 396, name: "03-popover-pro-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: nil, model: model, prefs: prefs)

        // MARK: Compacto (Pro)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light, compact: true)
        capture(PopoverView(), width: 312, name: "04-popover-compact-pro", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)
        capture(PopoverView(), width: 312, name: "05-popover-compact-pro-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: nil, model: model, prefs: prefs)

        // MARK: Aviso de app inactiva (Pro)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light)
        let candidateApp = model.apps.first(where: { !$0.isSystemApp }) ?? model.apps.first
        let candidate = InactiveCandidate(
            key: candidateApp?.id ?? "demo",
            name: candidateApp?.name ?? "Firefox",
            footprint: candidateApp?.footprint ?? (1_000 * 1_048_576),
            idleSeconds: 960
        )
        model.snapshotSetState(candidate: candidate)
        capture(PopoverView(), width: 396, name: "06-popover-alert-pro", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)

        // MARK: Resultado y progreso

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light)
        model.snapshotSetState(report: CleanupReport(
            kind: .quick,
            cacheFreed: 1_240 * 1_048_576,
            availableDelta: 80 * 1_048_576,
            closedApps: [],
            failedApps: [],
            purgeOutcome: .purged(output: nil),
            duration: 2.4,
            timestamp: Date()
        ))
        capture(PopoverView(), width: 396, name: "07-popover-report", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light)
        model.snapshotSetState(active: ActiveCleanup(kind: .quick, progress: 0.64, message: L("Requesting from kernel…"), startedAt: Date()))
        capture(PopoverView(), width: 396, name: "08-popover-progress", outDir: outDir, appearance: .aqua, fixedHeight: nil, model: model, prefs: prefs)

        // MARK: Torre de control

        model = makeFreeModel(prefs: prefs, cleansUsed: 2)
        capture(DashboardView(initialTab: .overview), width: 1000, name: "09-dashboard-free-overview", outDir: outDir, appearance: .aqua, fixedHeight: 700, model: model, prefs: prefs)
        capture(DashboardView(initialTab: .apps), width: 1000, name: "10-dashboard-free-apps", outDir: outDir, appearance: .aqua, fixedHeight: 700, model: model, prefs: prefs)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light, seedHistory: true)
        capture(DashboardView(initialTab: .overview), width: 1000, name: "11-dashboard-pro-overview", outDir: outDir, appearance: .aqua, fixedHeight: 700, model: model, prefs: prefs)
        capture(DashboardView(initialTab: .apps), width: 1000, name: "12-dashboard-pro-apps", outDir: outDir, appearance: .aqua, fixedHeight: 700, model: model, prefs: prefs)
        capture(DashboardView(initialTab: .overview), width: 1000, name: "13-dashboard-pro-overview-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 700, model: model, prefs: prefs)
        capture(DashboardView(initialTab: .apps), width: 1000, name: "14-dashboard-pro-apps-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 700, model: model, prefs: prefs)

        // MARK: Boleto de la Edición Piloto

        model = makeFreeModel(prefs: prefs, cleansUsed: 3)
        capture(PaywallView(reason: .historyChart, onBuy: {}, onEnterKey: {}, onClose: {}), width: 620, name: "15-paywall-light", outDir: outDir, appearance: .aqua, fixedHeight: 700, model: model, prefs: prefs)
        capture(PaywallView(reason: .quickLimitReached, onBuy: {}, onEnterKey: {}, onClose: {}), width: 620, name: "16-paywall-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 700, model: model, prefs: prefs)

        // MARK: Ajustes · gratis y Pro

        model = makeFreeModel(prefs: prefs, cleansUsed: 1)
        capture(SettingsView(initialSection: .general), width: 820, name: "20-settings-general-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .menuBar), width: 820, name: "22-settings-menubar-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .appearance), width: 820, name: "24-settings-appearance-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .cleanup), width: 820, name: "26-settings-cleanup-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .alerts), width: 820, name: "28-settings-alerts-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .license), width: 820, name: "30-settings-license-free", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)

        model = makeProModel(prefs: prefs, accent: .laton, appearance: .light)
        capture(SettingsView(initialSection: .general), width: 820, name: "21-settings-general-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .menuBar), width: 820, name: "23-settings-menubar-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .appearance), width: 820, name: "25-settings-appearance-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .cleanup), width: 820, name: "27-settings-cleanup-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .alerts), width: 820, name: "29-settings-alerts-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .license), width: 820, name: "31-settings-license-pro", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .about), width: 820, name: "32-settings-about", outDir: outDir, appearance: .aqua, fixedHeight: 640, model: model, prefs: prefs)

        model = makeProModel(prefs: prefs, accent: .cielo, appearance: .dark)
        capture(SettingsView(initialSection: .menuBar), width: 820, name: "33-settings-menubar-pro-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .license), width: 820, name: "34-settings-license-pro-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 640, model: model, prefs: prefs)
        capture(SettingsView(initialSection: .general), width: 820, name: "35-settings-general-pro-dark", outDir: outDir, appearance: .darkAqua, fixedHeight: 640, model: model, prefs: prefs)

        print("Capturas generadas en \(outDir.path)")
        exit(0)
    }

    // MARK: - Datos de demostración

    @MainActor
    static func makeFreeModel(prefs: Preferences, cleansUsed: Int) -> AppModel {
        prefs.enforceFreeTierDefaults()
        let model = AppModel(preferences: prefs)
        model.refreshNow()
        model.scanAppsNow()
        model.snapshotSetLicense(nil, freeCleansUsed: cleansUsed)
        return model
    }

    @MainActor
    static func makeProModel(
        prefs: Preferences,
        accent: AccentOption,
        appearance: AppAppearance,
        compact: Bool = false,
        seedHistory: Bool = false
    ) -> AppModel {
        prefs.accent = accent
        prefs.appearance = appearance
        prefs.compactMode = compact
        let model = AppModel(preferences: prefs)
        model.refreshNow()
        model.scanAppsNow()
        model.snapshotSetLicense(demoLicense, freeCleansUsed: 0)
        if seedHistory {
            model.snapshotSetHistory(syntheticHistory(endingAt: model.snapshot, now: Date()))
        }
        return model
    }

    /// Serie suave y determinista para comprobar la gráfica de la bitácora (solo capturas).
    static func syntheticHistory(endingAt base: MemorySnapshot, now: Date) -> [MemorySnapshot] {
        var seeded: [MemorySnapshot] = []
        let sampleCount = 48
        for index in 0..<sampleCount {
            let t = Double(index) / Double(sampleCount - 1)
            let wave = 0.028 * sin(t * 5.2) + 0.011 * sin(t * 11.0 + 0.8) + 0.007 * sin(t * 19.0)
            let desiredUsed = min(max(base.usedFraction - 0.075 + 0.075 * t + wave, 0.08), 0.96)
            let factor = desiredUsed / max(base.usedFraction, 0.01)
            let total = base.total
            let app = min(total, UInt64(Double(base.app) * factor))
            let wired = min(total - app, UInt64(Double(base.wired) * factor))
            let compressed = min(total - app - wired, UInt64(Double(base.compressed) * (factor + 0.04 * sin(t * 7.0))))
            let remaining = total - app - wired - compressed
            let cacheFactor = 0.94 + 0.10 * sin(t * 8.0 + 0.4)
            let cached = min(remaining, UInt64(Double(base.cached) * cacheFactor))
            seeded.append(MemorySnapshot(
                timestamp: now.addingTimeInterval(-Double(sampleCount - 1 - index) * 1.5),
                total: total,
                app: app,
                wired: wired,
                compressed: compressed,
                cached: cached,
                swapTotal: base.swapTotal,
                swapUsed: base.swapUsed,
                kernelPressure: base.kernelPressure,
                kernelPressureRaw: base.kernelPressureRaw,
                systemFreePercent: base.systemFreePercent
            ))
        }
        return seeded
    }

    // MARK: - Render a PNG

    @MainActor
    static func capture<V: View>(
        _ view: V,
        width: CGFloat,
        name: String,
        outDir: URL,
        appearance: NSAppearance.Name,
        fixedHeight: CGFloat?,
        model: AppModel,
        prefs: Preferences
    ) {
        let nsAppearance = NSAppearance(named: appearance)
        let root = view
            .environmentObject(model)
            .environmentObject(prefs)
            .environment(\.colorScheme, appearance == .darkAqua ? .dark : .light)

        let hosting = NSHostingView(rootView: root)
        hosting.appearance = nsAppearance
        var height = fixedHeight ?? 100
        hosting.frame = NSRect(x: 0, y: 0, width: width, height: height)
        hosting.layoutSubtreeIfNeeded()
        if fixedHeight == nil {
            let fitting = hosting.fittingSize
            if fitting.height > 10 { height = ceil(fitting.height) }
            hosting.frame = NSRect(x: 0, y: 0, width: width, height: height)
        }

        let window = NSWindow(
            contentRect: NSRect(x: -4000, y: -4000, width: width, height: height),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = nsAppearance
        window.backgroundColor = .clear
        window.isOpaque = false
        window.contentView = hosting
        window.orderFrontRegardless()

        for _ in 0..<6 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.06))
            hosting.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
        }

        let bounds = hosting.bounds
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: bounds) else {
            print("No se pudo crear el bitmap para \(name)")
            window.orderOut(nil)
            return
        }
        hosting.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            print("No se pudo codificar \(name)")
            window.orderOut(nil)
            return
        }
        let file = outDir.appendingPathComponent("\(name).png")
        try? data.write(to: file)
        print("  · \(name).png  \(Int(bounds.width))×\(Int(bounds.height))")
        window.orderOut(nil)
    }
}
