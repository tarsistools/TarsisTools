import Foundation
import AppKit
import Combine
import AireCore

enum CleanupKind: Equatable {
    case quick
    case deep
    case automatic

    var reportTitle: String {
        switch self {
        case .quick: return L("Cleanup complete")
        case .deep: return L("Deep cleanup complete")
        case .automatic: return L("Automatic cleanup complete")
        }
    }
}

/// Motivo por el que se abre el boleto de la Edición Piloto.
enum PaywallReason: Equatable {
    case pilotEdition
    case quickLimitReached
    case deepCleanup
    case autoCleanup
    case inactiveAlerts
    case notifications
    case menuBarCustomization
    case appearanceCustomization
    case compactMode
    case historyChart
    case alertsSettings

    var headline: String {
        switch self {
        case .pilotEdition: return L("Take the controls of your Mac")
        case .quickLimitReached: return L("You've used your 3 free memory releases today")
        case .deepCleanup: return L("Deep cleanup: the copilot takes the controls")
        case .autoCleanup: return L("Automatic memory copilot")
        case .inactiveAlerts: return L("Idle app alerts")
        case .notifications: return L("Cockpit notifications")
        case .menuBarCustomization: return L("Customize your menu bar")
        case .appearanceCustomization: return L("Choose your cockpit colors")
        case .compactMode: return L("Pocket-sized compact mode")
        case .historyChart: return L("Flight log")
        case .alertsSettings: return L("Smart alerts")
        }
    }

    var message: String {
        switch self {
        case .pilotEdition:
            return L("Unlock the Pilot Edition with a one-time €19 payment: unlimited releases, automatic copilot, idle app alerts, flight log and a cockpit to your taste. Up to 2 Macs with a perpetual license.")
        case .quickLimitReached:
            return L("The free plan includes 3 quick releases per day. With the Pilot Edition the hangar is always open: free memory without limits and turn on the automatic copilot.")
        case .deepCleanup:
            return L("The Pilot Edition reviews idle apps, proposes a flight plan with what will be closed and only closes them if you confirm. System and ignored apps always stay protected.")
        case .autoCleanup:
            return L("Set an available-memory threshold and let Aire purge caches when the gauge drops. Includes a cooldown between attempts and a safety margin at launch.")
        case .inactiveAlerts:
            return L("Aire watches apps that have been in the background for too long, alerts you inside the panel and lets you close or ignore them with one click.")
        case .notifications:
            return L("Get notifications in Notification Center with actions to close or ignore the idle app, even when the panel is closed.")
        case .menuBarCustomization:
            return L("Choose what the menu bar shows —percentage, memory used, available or icon only—, show or hide the emblem and adjust the warning and critical thresholds.")
        case .appearanceCustomization:
            return L("Unlock the Parchment and Night themes, the four cockpit pigments (Brass, Crimson, Patina and Sky) and apply the look instantly across all windows.")
        case .compactMode:
            return L("Shrink the panel to the essentials: altimeter, available memory, pressure and the release button. Ideal for keeping flight control on small screens.")
        case .historyChart:
            return L("See the trend chart of recent readings, memory variation and the full composition of the flight in the memory panel.")
        case .alertsSettings:
            return L("Set idle time, minimum usage, ignored apps and notifications from Settings › Alerts.")
        }
    }
}

struct ActiveCleanup: Equatable {
    let kind: CleanupKind
    var progress: Double
    var message: String
    let startedAt: Date
}

struct CleanupReport: Equatable {
    let kind: CleanupKind
    let cacheFreed: UInt64
    let availableDelta: Int64
    let closedApps: [String]
    let failedApps: [String]
    let purgeOutcome: PurgeOutcome
    let duration: TimeInterval
    let timestamp: Date

    var hasWarning: Bool {
        if !failedApps.isEmpty { return true }
        if case .purged = purgeOutcome { return false }
        return true
    }

    var title: String {
        guard hasWarning else { return kind.reportTitle }
        switch kind {
        case .quick: return L("Cleanup completed with notices")
        case .deep: return L("Deep cleanup with notices")
        case .automatic: return L("Automatic cleanup with notices")
        }
    }

    var summary: String {
        var parts: [String] = []

        switch purgeOutcome {
        case .purged:
            if cacheFreed >= 1_048_576 {
                parts.append(L("Released %@ of cache.", MemoryFormat.bytes(cacheFreed)))
            } else {
                parts.append(L("Cache was already optimized; there was nothing to release."))
            }
        case .cancelled:
            parts.append(L("System cache was not purged because authorization was cancelled."))
        case .unavailable(let message):
            parts.append(message)
        case .failed(let message):
            parts.append(L("Could not purge the cache: %@", message))
        }

        if !closedApps.isEmpty {
            let count = closedApps.count
            let names = closedApps.prefix(2).joined(separator: ", ")
            let suffix = count > 2 ? "…" : ""
            parts.append(L("Apps closed: %ld (%@%@).", count, names, suffix))
            if availableDelta >= 100 * 1_048_576 {
                parts.append(L("Available memory %@.", MemoryFormat.delta(availableDelta)))
            }
        }

        if !failedApps.isEmpty {
            let names = failedApps.prefix(2).joined(separator: ", ")
            let suffix = failedApps.count > 2 ? "…" : ""
            parts.append(L("Could not close: %@%@. They may be asking to save changes.", names, suffix))
        }

        return parts.joined(separator: " ")
    }
}

/// Estado central de Aire. Coordina muestreo, apps, inactividad, limpiezas,
/// notificaciones y la barra de menús. Todo se ejecuta en el hilo principal;
/// las operaciones lentas (purge) se delegan a servicios en segundo plano.
@MainActor
final class AppModel: ObservableObject {
    let prefs: Preferences

    // MARK: Servicios

    private let sampler = MemorySampler()
    private let appsProvider = RunningAppsProvider()
    private let purgeService = PurgeService.shared
    private let notificationService = NotificationService.shared

    // MARK: Estado publicado

    @Published private(set) var snapshot: MemorySnapshot = .zero
    @Published private(set) var history: [MemorySnapshot] = []
    @Published private(set) var apps: [MonitoredApp] = []
    @Published private(set) var severity: MemoryPressureLevel = .normal
    @Published private(set) var insight = MemoryInsight(
        title: L("All clear"),
        message: L("macOS is managing memory well. Cache speeds up your apps; there is no need to force it."),
        systemImage: "checkmark.seal.fill",
        tone: .positive
    )
    @Published private(set) var activeCleanup: ActiveCleanup?
    @Published private(set) var lastCleanupReport: CleanupReport?
    @Published var toast: ToastMessage?
    @Published private(set) var inactiveCandidate: InactiveCandidate?
    @Published private(set) var closingAppIDs: Set<String> = []
    @Published private(set) var isPopoverOpen = false
    @Published private(set) var isDashboardOpen = false
    @Published private(set) var lastAppsScan: Date?
    @Published private(set) var licenseInfo: LicenseInfo?
    @Published private(set) var isLicenseBusy = false
    @Published private(set) var needsLicenseRevalidation = false
    @Published private(set) var licenseActionMessage: String?
    @Published private(set) var freeCleansUsedToday = 0

    var isBusy: Bool {
        activeCleanup != nil || isStartingCleanup
    }

    /// La Edición Piloto está activa en este Mac.
    var isPro: Bool { licenseInfo != nil }

    /// Liberaciones rápidas gratuitas que quedan hoy (para Pro no aplica: usar isPro).
    var remainingFreeCleans: Int {
        FreeTierPolicy.remainingQuickCleans(used: freeCleansUsedToday, isPro: isPro)
    }

    var canUseFreeQuickClean: Bool {
        FreeTierPolicy.canUseQuickClean(used: freeCleansUsedToday, isPro: isPro)
    }

    // MARK: Closures hacia la capa de ventanas

    var onPresentationChange: (@MainActor () -> Void)?
    var onOpenSettings: (@MainActor () -> Void)?
    var onOpenDashboard: (@MainActor () -> Void)?
    var onRequestClosePopover: (@MainActor () -> Void)?
    var onRequestPaywall: (@MainActor (PaywallReason) -> Void)?
    var onLanguageChange: (@MainActor () -> Void)?

    // MARK: Estado interno

    private var detector = InactivityDetector()
    private var notifiedInactiveKeys: Set<String> = []
    private var timerCancellable: AnyCancellable?
    private var currentTickInterval: TimeInterval = 0
    private var lastAppsScanDate = Date.distantPast
    private var workspaceObservers: [NSObjectProtocol] = []
    private var lastCleanupAttempt: Date?
    private var autoRefreshArmedAt: Date?
    private var isStartingCleanup = false
    private var toastDismissTask: Task<Void, Never>?
    private let historyCapacity = 80
    private let autoRefreshCooldown: TimeInterval = 300
    private var freeCleanCounter = DailyCounter()
    private let freeCleanDayDefaultsKey = "aire.freeClean.dayKey"
    private let freeCleanCountDefaultsKey = "aire.freeClean.count"
    private var isEnforcingTierPreferences = false
    private var appliedLanguage: AppLanguage = .system

    init(preferences: Preferences) {
        self.prefs = preferences
        appliedLanguage = preferences.language
        prefs.onChange = { [weak self] in
            self?.preferencesDidChange()
        }

        notificationService.onQuit = { [weak self] key in
            Task { @MainActor in
                await self?.closeAppFromAlert(key: key)
            }
        }
        notificationService.onIgnore = { [weak self] key in
            Task { @MainActor in
                self?.ignoreFromAlert(key: key)
            }
        }
        notificationService.onOpen = { [weak self] in
            Task { @MainActor in
                self?.openDashboard()
            }
        }

        // Cuota gratuita diaria y estado local de licencia (Llavero + gracia offline).
        let defaults = UserDefaults.standard
        let storedCounter = DailyCounter(
            dayKey: defaults.string(forKey: freeCleanDayDefaultsKey) ?? "",
            count: defaults.integer(forKey: freeCleanCountDefaultsKey)
        ).normalized(for: Date())
        freeCleanCounter = storedCounter
        freeCleansUsedToday = storedCounter.count
        defaults.set(storedCounter.dayKey, forKey: freeCleanDayDefaultsKey)
        defaults.set(storedCounter.count, forKey: freeCleanCountDefaultsKey)

        licenseInfo = LicenseManager.initialStatusInfo()
        needsLicenseRevalidation = LicenseManager.needsValidation()

        observeWorkspace()
    }

    // MARK: Ciclo de vida

    func start() {
        // El plan gratuito usa la cabina estándar; Pro estrena los ajustes recomendados una vez.
        isEnforcingTierPreferences = true
        if isPro {
            prefs.applyProWelcomeDefaultsIfNeeded()
        } else {
            prefs.enforceFreeTierDefaults()
        }
        isEnforcingTierPreferences = false

        refreshFreeQuota()
        NSApp.appearance = prefs.appearance.nsAppearance
        HotKeyManager.shared.setEnabled(prefs.hotkeyEnabled)
        notificationService.refreshStatus()
        autoRefreshArmedAt = Date().addingTimeInterval(45)
        refreshNow()
        scanAppsNow()
        scheduleTimer(force: true)

        if LicenseManager.hasStoredCredentials {
            Task { [weak self] in
                await self?.validateStoredLicenseOnLaunch()
            }
        }
    }

    private func observeWorkspace() {
        let center = NSWorkspace.shared.notificationCenter

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let key = app.bundleIdentifier ?? "pid:\(app.processIdentifier)"
            Task { @MainActor [weak self] in
                self?.handleActivation(key: key)
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            let key = app.bundleIdentifier ?? "pid:\(app.processIdentifier)"
            Task { @MainActor [weak self] in
                self?.handleTermination(key: key)
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.refreshNow()
                self.scanAppsNow()
                self.evaluateAutoRefresh(now: Date())
            }
        })
    }

    private func handleActivation(key: String) {
        detector.markActive(key: key)
        notifiedInactiveKeys.remove(key)
        scanAppsNow()
        refreshNow()
    }

    private func handleTermination(key: String) {
        detector.markTerminated(key: key)
        notifiedInactiveKeys.remove(key)
        scanAppsNow()
        refreshNow()
    }

    // MARK: Temporizadores y refresco

    private var desiredTickInterval: TimeInterval {
        if isPopoverOpen || isDashboardOpen {
            return 1.5
        }
        return min(max(prefs.refreshInterval, 1), 30)
    }

    private func scheduleTimer(force: Bool = false) {
        let interval = desiredTickInterval
        if !force, timerCancellable != nil, abs(currentTickInterval - interval) < 0.01 {
            return
        }
        timerCancellable?.cancel()
        currentTickInterval = interval
        timerCancellable = Timer.publish(every: interval, tolerance: interval * 0.2, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.tick()
                }
            }
    }

    private func tick() {
        let now = Date()
        refreshFreeQuota(now: now)
        refreshNow(now: now)

        let panelOpen = isPopoverOpen || isDashboardOpen
        let scanInterval: TimeInterval = panelOpen ? 5.0 : 30.0
        let shouldScan = panelOpen || prefs.inactiveAlertsEnabled
        if shouldScan, now.timeIntervalSince(lastAppsScanDate) >= scanInterval {
            scanAppsNow(now: now)
        }

        evaluateAutoRefresh(now: now)
    }

    /// Fuerza una lectura inmediata de memoria y apps (botón de actualizar).
    func updateNow() {
        refreshNow()
        scanAppsNow()
    }

    /// Lee la memoria del kernel y actualiza snapshot, severidad, historial y recomendación.
    func refreshNow(now: Date = Date()) {
        guard let newSnapshot = sampler.sample(now: now) else { return }
        snapshot = newSnapshot

        let newSeverity = PressureEvaluator.severity(
            for: newSnapshot,
            warningAvailablePercent: prefs.warningThreshold,
            criticalAvailablePercent: prefs.criticalThreshold
        )
        if severity != newSeverity {
            severity = newSeverity
        }

        if let last = history.last, now.timeIntervalSince(last.timestamp) < 0.4 {
            history[history.count - 1] = newSnapshot
        } else {
            history.append(newSnapshot)
            if history.count > historyCapacity {
                history.removeFirst(history.count - historyCapacity)
            }
        }

        updateInsight(now: now)
        onPresentationChange?()
    }

    private func updateInsight(now: Date) {
        let top = apps.first.map { app in
            AppMemorySummary(
                name: app.name,
                footprint: app.footprint,
                isActive: app.isActive,
                idleSeconds: detector.idleSeconds(for: app.id, now: now)
            )
        }
        insight = MemoryAdvisor.insight(for: snapshot, severity: severity, topApp: top)
    }

    func scanAppsNow(now: Date = Date()) {
        apps = appsProvider.scan()
        lastAppsScanDate = now
        lastAppsScan = now
        updateInactivity(now: now)
        updateInsight(now: now)
    }

    private func updateInactivity(now: Date) {
        let alertsActive = prefs.inactiveAlertsEnabled && isPro
        let threshold: TimeInterval = alertsActive
            ? max(60, prefs.inactivityMinutes * 60)
            : .greatestFiniteMagnitude
        let minimumFootprint = UInt64(max(1, prefs.inactiveMinMemoryMB)) * 1_048_576
        let policy = InactivityPolicy(
            threshold: threshold,
            minimumFootprint: minimumFootprint,
            ignoredKeys: prefs.ignoredKeySet
        )
        let observations = apps.map {
            AppObservation(key: $0.id, name: $0.name, footprint: $0.footprint, isActive: $0.isActive)
        }
        let candidates = detector.update(observations: observations, now: now, policy: policy)

        guard alertsActive else {
            inactiveCandidate = nil
            notifiedInactiveKeys.removeAll()
            return
        }

        let systemKeys = Set(apps.filter(\.isSystemApp).map(\.id))
        let valid = candidates.filter { !systemKeys.contains($0.key) }
        let validKeys = Set(valid.map(\.key))
        notifiedInactiveKeys.formIntersection(validKeys)
        inactiveCandidate = valid.first

        if prefs.notificationsEnabled, isPro, let next = valid.first(where: { !notifiedInactiveKeys.contains($0.key) }) {
            notifiedInactiveKeys.insert(next.key)
            Task { [weak self] in
                await self?.notificationService.notifyInactive(
                    key: next.key,
                    appName: next.name,
                    footprint: next.footprint,
                    idleSeconds: next.idleSeconds
                )
            }
        }
    }

    private func evaluateAutoRefresh(now: Date) {
        guard isPro else { return }
        guard let armedAt = autoRefreshArmedAt, now >= armedAt else { return }
        let policy = AutoRefreshPolicy(
            enabled: prefs.autoRefreshEnabled,
            availableThresholdPercent: prefs.autoRefreshThreshold,
            cooldown: autoRefreshCooldown
        )
        guard policy.shouldRefresh(
            snapshot: snapshot,
            now: now,
            lastAttempt: lastCleanupAttempt,
            isBusy: isBusy
        ) else { return }
        quickRefresh(automatic: true)
    }

    private func preferencesDidChange() {
        if isEnforcingTierPreferences { return }
        if appliedLanguage != prefs.language {
            appliedLanguage = prefs.language
            onLanguageChange?()
        }
        NSApp.appearance = prefs.appearance.nsAppearance
        HotKeyManager.shared.setEnabled(prefs.hotkeyEnabled)
        scheduleTimer()
        refreshNow()
        scanAppsNow()
        onPresentationChange?()
    }

    // MARK: Paneles

    func setPopoverOpen(_ open: Bool) {
        guard isPopoverOpen != open else { return }
        aireDebugLog("setPopoverOpen \(open)")
        isPopoverOpen = open
        scheduleTimer()
        if open {
            refreshNow()
            scanAppsNow()
        }
    }

    func setDashboardOpen(_ open: Bool) {
        guard isDashboardOpen != open else { return }
        isDashboardOpen = open
        scheduleTimer()
        if open {
            refreshNow()
            scanAppsNow()
        }
    }

    func openSettings() {
        aireDebugLog("openSettings solicitado")
        onOpenSettings?()
    }

    func openDashboard() {
        aireDebugLog("openDashboard solicitado")
        onOpenDashboard?()
    }

    // MARK: Apps

    func idleSeconds(for app: MonitoredApp) -> TimeInterval? {
        detector.idleSeconds(for: app.id, now: Date())
    }

    func isIgnored(_ app: MonitoredApp) -> Bool {
        prefs.ignoredKeySet.contains(app.id)
    }

    func setIgnored(_ app: MonitoredApp, _ ignored: Bool) {
        if ignored {
            prefs.addIgnored(app.id)
        } else {
            prefs.removeIgnored(app.id)
        }
    }

    /// Cierra una app de forma ordenada (o forzada si se pide). Nunca toca apps del sistema.
    @discardableResult
    func closeApp(_ app: MonitoredApp, force: Bool = false) async -> Bool {
        guard !app.isSystemApp else {
            showToast(ToastMessage(kind: .info, text: L("%@ is a system app and is protected by Aire.", app.name)))
            return false
        }
        guard !closingAppIDs.contains(app.id) else { return false }
        aireDebugLog("closeApp inicio name=\(app.name) pid=\(app.pid) force=\(force)")
        closingAppIDs.insert(app.id)
        defer { closingAppIDs.remove(app.id) }

        let before = sampler.sample() ?? snapshot
        let didClose = await terminateAndWait(app, force: force, timeout: force ? 2.0 : 3.0)
        aireDebugLog("closeApp resultado name=\(app.name) cerrada=\(didClose)")

        if didClose {
            try? await Task.sleep(nanoseconds: 650_000_000)
            refreshNow()
            scanAppsNow()
            let delta = Int64(snapshot.available) - Int64(before.available)
            let tail = delta >= 64 * 1_048_576
                ? L("Available memory %@.", MemoryFormat.delta(delta))
                : L("Done.")
            showToast(ToastMessage(kind: .success, text: L("%@ closed. %@", app.name, tail)))
            return true
        }

        showToast(ToastMessage(
            kind: .warning,
            text: L("%@ is still open. It may be asking to save changes.", app.name)
        ))
        return false
    }

    private func terminateAndWait(_ app: MonitoredApp, force: Bool, timeout: TimeInterval) async -> Bool {
        guard let running = NSRunningApplication(processIdentifier: app.pid), !running.isTerminated else {
            return true
        }
        let requested = force ? running.forceTerminate() : running.terminate()
        guard requested else { return false }

        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if running.isTerminated { return true }
            try? await Task.sleep(nanoseconds: 150_000_000)
        }
        return running.isTerminated
    }

    func confirmForceClose(_ app: MonitoredApp) {
        guard !app.isSystemApp else {
            showToast(ToastMessage(kind: .info, text: L("%@ is a system app and is protected by Aire.", app.name)))
            return
        }
        onRequestClosePopover?()
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = L("Force quit %@?", app.name)
        alert.informativeText = L("Unsaved changes will be lost. Use this only if the app is not responding.")
        alert.addButton(withTitle: L("Force Quit"))
        alert.addButton(withTitle: L("Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            Task { [weak self] in
                _ = await self?.closeApp(app, force: true)
            }
        }
    }

    func closeInactiveCandidate() async {
        guard let candidate = inactiveCandidate else { return }
        if let app = apps.first(where: { $0.id == candidate.key }) {
            _ = await closeApp(app)
        } else {
            scanAppsNow()
            if let app = apps.first(where: { $0.id == candidate.key }) {
                _ = await closeApp(app)
            }
        }
    }

    func ignoreInactiveCandidate() {
        guard let candidate = inactiveCandidate else { return }
        prefs.addIgnored(candidate.key)
    }

    private func closeAppFromAlert(key: String) async {
        if let app = apps.first(where: { $0.id == key }) {
            _ = await closeApp(app)
        } else {
            scanAppsNow()
            if let app = apps.first(where: { $0.id == key }) {
                _ = await closeApp(app)
            }
        }
    }

    private func ignoreFromAlert(key: String) {
        prefs.addIgnored(key)
    }

    // MARK: Limpieza

    /// Limpieza rápida: vacía las cachés del sistema con `purge` (previa autorización).
    /// En el plan gratuito se permiten 3 al día; la Edición Piloto no tiene límite.
    func quickRefresh(automatic: Bool = false) {
        guard !isBusy else { return }
        if automatic {
            guard isPro else { return }
            aireDebugLog("quickRefresh inicio automatic=true")
            isStartingCleanup = true
            Task { [weak self] in
                await self?.runCleanup(kind: .automatic, appsToClose: [], consumeFreeCredit: false)
            }
            return
        }

        refreshFreeQuota()
        guard FreeTierPolicy.canUseQuickClean(used: freeCleansUsedToday, isPro: isPro) else {
            aireDebugLog("quickRefresh bloqueado por cuota gratuita")
            presentPaywall(.quickLimitReached)
            return
        }

        let consumeFreeCredit = !isPro
        aireDebugLog("quickRefresh inicio automatic=false creditoGratis=\(consumeFreeCredit)")
        isStartingCleanup = true
        Task { [weak self] in
            await self?.runCleanup(kind: .quick, appsToClose: [], consumeFreeCredit: consumeFreeCredit)
        }
    }

    /// Limpieza profunda (Pro): propone cerrar apps inactivas pesadas y luego vacía las cachés.
    func deepRefresh() {
        guard requirePro(.deepCleanup) else { return }
        guard !isBusy else { return }
        scanAppsNow()

        let candidates = inactiveCandidatesForDeepCleanup()
        let total = candidates.reduce(UInt64(0)) { $0 + $1.footprint }

        onRequestClosePopover?()

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = L("Deep cleanup")
        if candidates.isEmpty {
            alert.informativeText = L("No idle apps exceed 150 MB, so none will be closed. System caches will be purged to recover headroom.\n\nmacOS will ask for administrator authorization.")
        } else {
            let lines = candidates.prefix(6).map {
                "• \($0.name) — \(MemoryFormat.bytes($0.footprint))"
            }.joined(separator: "\n")
            let extra = candidates.count > 6 ? L("\n… and %ld more", candidates.count - 6) : ""
            alert.informativeText = L("Closing %ld idle apps using %@ and then purging system caches.\n\n%@%@\n\nApps may ask you to save changes. macOS will ask for administrator authorization to purge the caches.", candidates.count, MemoryFormat.bytes(total), lines, extra)
        }
        alert.addButton(withTitle: candidates.isEmpty ? L("Continue") : L("Close apps and clean"))
        alert.addButton(withTitle: L("Cancel"))

        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        isStartingCleanup = true
        Task { [weak self] in
            await self?.runCleanup(kind: .deep, appsToClose: candidates, consumeFreeCredit: false)
        }
    }

    private func inactiveCandidatesForDeepCleanup() -> [MonitoredApp] {
        let policy = InactiveSelectionPolicy(
            minimumFootprint: 150 * 1_048_576,
            ignoredKeys: prefs.ignoredKeySet,
            protectedKeys: AppProtection.systemBundleIDs
        )
        let tuples: [(key: String, name: String, footprint: UInt64, isActive: Bool)] = apps.map {
            (key: $0.id, name: $0.name, footprint: $0.footprint, isActive: $0.isActive)
        }
        let selected = policy.candidates(from: tuples)
        let byKey = Dictionary(uniqueKeysWithValues: apps.map { ($0.id, $0) })
        return selected.compactMap { byKey[$0.key] }
    }

    private func runCleanup(kind: CleanupKind, appsToClose: [MonitoredApp], consumeFreeCredit: Bool = false) async {
        isStartingCleanup = false
        guard activeCleanup == nil else { return }

        let started = Date()
        lastCleanupAttempt = started
        lastCleanupReport = nil
        activeCleanup = ActiveCleanup(
            kind: kind,
            progress: 0.05,
            message: appsToClose.isEmpty ? L("Preparing cleanup…") : L("Closing idle apps…"),
            startedAt: started
        )

        let before = sampler.sample() ?? snapshot
        var closed: [String] = []
        var failed: [String] = []

        if !appsToClose.isEmpty {
            for (index, app) in appsToClose.enumerated() {
                let didClose = await terminateAndWait(app, force: false, timeout: 2.5)
                if didClose {
                    closed.append(app.name)
                } else {
                    failed.append(app.name)
                }
                let fraction = Double(index + 1) / Double(appsToClose.count)
                activeCleanup?.progress = max(activeCleanup?.progress ?? 0.08, 0.08 + 0.17 * fraction)
                activeCleanup?.message = L("Closing idle apps…")
            }
            if let active = activeCleanup, active.progress < 0.26 {
                activeCleanup?.progress = 0.26
            }
            activeCleanup?.message = L("Purging system caches…")
        }

        let animator = startProgressAnimator(from: activeCleanup?.progress ?? 0.05)
        let outcome = await purgeService.purge()
        animator.cancel()
        aireDebugLog("limpieza terminada outcome=\(outcome) cerradas=\(closed) fallidas=\(failed)")

        if outcome.isPurged {
            if consumeFreeCredit {
                consumeFreeCleanCredit()
            }
            activeCleanup?.progress = 0.94
            activeCleanup?.message = L("Measuring result…")
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        // Damos un instante al kernel para consolidar las páginas liberadas.
        try? await Task.sleep(nanoseconds: 250_000_000)

        refreshNow()
        scanAppsNow()
        let after = snapshot
        let cacheFreed = before.cached > after.cached ? before.cached - after.cached : 0
        let availableDelta = Int64(after.available) - Int64(before.available)

        let report = CleanupReport(
            kind: kind,
            cacheFreed: cacheFreed,
            availableDelta: availableDelta,
            closedApps: closed,
            failedApps: failed,
            purgeOutcome: outcome,
            duration: Date().timeIntervalSince(started),
            timestamp: Date()
        )

        activeCleanup?.progress = 1.0
        activeCleanup?.message = L("Done")

        switch outcome {
        case .purged:
            lastCleanupReport = report
        case .cancelled:
            if closed.isEmpty {
                if kind != .automatic {
                    showToast(ToastMessage(kind: .info, text: L("Cleanup cancelled. The system cache was not modified.")))
                }
            } else {
                lastCleanupReport = report
            }
        case .unavailable(let message):
            if closed.isEmpty {
                showToast(ToastMessage(kind: .error, text: message))
            } else {
                lastCleanupReport = report
            }
        case .failed(let message):
            if closed.isEmpty {
                showToast(ToastMessage(kind: .error, text: L("Could not clean: %@", message)))
            } else {
                lastCleanupReport = report
            }
        }

        // Dejamos que el 100 % sea visible un instante antes de volver al estado normal.
        try? await Task.sleep(nanoseconds: 350_000_000)
        activeCleanup = nil
        refreshNow()
        scanAppsNow()
    }

    private func startProgressAnimator(from start: Double) -> Task<Void, Never> {
        Task { @MainActor [weak self] in
            let steps: [(progress: Double, message: String, delay: UInt64)] = [
                (0.20, L("Purging system caches…"), 350_000_000),
                (0.42, L("Freeing inactive pages…"), 650_000_000),
                (0.64, L("Requesting from kernel…"), 900_000_000),
                (0.82, L("Consolidating changes…"), 1_400_000_000),
                (0.88, L("Finishing cleanup…"), 2_000_000_000)
            ]
            for step in steps {
                try? await Task.sleep(nanoseconds: step.delay)
                if Task.isCancelled { break }
                guard let self, self.activeCleanup != nil else { break }
                let next = min(0.90, max(self.activeCleanup?.progress ?? 0, max(start, step.progress)))
                self.activeCleanup?.progress = next
                self.activeCleanup?.message = step.message
            }
        }
    }

    func dismissReport() {
        lastCleanupReport = nil
    }

    // MARK: Edición Piloto, cuota gratuita y paywall

    /// Devuelve true si la Edición Piloto está activa; si no, abre el boleto de compra.
    @discardableResult
    func requirePro(_ reason: PaywallReason) -> Bool {
        if isPro { return true }
        presentPaywall(reason)
        return false
    }

    func presentPaywall(_ reason: PaywallReason) {
        aireDebugLog("paywall motivo=\(reason)")
        onRequestPaywall?(reason)
    }

    private func refreshFreeQuota(now: Date = Date()) {
        let normalized = freeCleanCounter.normalized(for: now)
        if normalized != freeCleanCounter || freeCleansUsedToday != normalized.count {
            freeCleanCounter = normalized
            freeCleansUsedToday = normalized.count
            let defaults = UserDefaults.standard
            defaults.set(normalized.dayKey, forKey: freeCleanDayDefaultsKey)
            defaults.set(normalized.count, forKey: freeCleanCountDefaultsKey)
        }
    }

    private func consumeFreeCleanCredit(now: Date = Date()) {
        var counter = freeCleanCounter.normalized(for: now)
        guard counter.consume(limit: FreeTierPolicy.dailyQuickCleanLimit, for: now) else { return }
        freeCleanCounter = counter
        freeCleansUsedToday = counter.count
        let defaults = UserDefaults.standard
        defaults.set(counter.dayKey, forKey: freeCleanDayDefaultsKey)
        defaults.set(counter.count, forKey: freeCleanCountDefaultsKey)
        onPresentationChange?()
    }

    /// Aplica los ajustes de cabina que corresponden al estado de licencia actual.
    private func applyTierPreferencesForCurrentLicense() {
        isEnforcingTierPreferences = true
        if isPro {
            prefs.applyProWelcomeDefaultsIfNeeded()
        } else {
            prefs.enforceFreeTierDefaults()
            inactiveCandidate = nil
            notifiedInactiveKeys.removeAll()
        }
        isEnforcingTierPreferences = false
        preferencesDidChange()
    }

    /// Activa una clave de licencia de Polar en este Mac.
    @discardableResult
    func activateLicense(_ key: String) async -> Bool {
        guard !isLicenseBusy else { return false }
        isLicenseBusy = true
        licenseActionMessage = nil
        defer { isLicenseBusy = false }
        do {
            let info = try await LicenseManager.activate(key)
            licenseInfo = info
            needsLicenseRevalidation = false
            applyTierPreferencesForCurrentLicense()
            aireDebugLog("licencia activada email=\(info.email)")
            return true
        } catch let error as LicenseError {
            licenseActionMessage = error.errorDescription
            return false
        } catch {
            licenseActionMessage = error.localizedDescription
            return false
        }
    }

    /// Revalida la licencia guardada contra Polar (botón Revalidar o al arrancar).
    @discardableResult
    func revalidateLicense() async -> Bool {
        guard !isLicenseBusy else { return false }
        isLicenseBusy = true
        licenseActionMessage = nil
        defer { isLicenseBusy = false }
        let wasPro = isPro
        do {
            let info = try await LicenseManager.validateStoredLicense()
            licenseInfo = info
            needsLicenseRevalidation = false
            if !wasPro {
                applyTierPreferencesForCurrentLicense()
            }
            aireDebugLog("licencia revalidada")
            return true
        } catch let error as LicenseError {
            licenseActionMessage = error.errorDescription
            switch error {
            case .revoked, .licenseNotActive, .notActivated:
                licenseInfo = nil
                needsLicenseRevalidation = false
                if wasPro { applyTierPreferencesForCurrentLicense() }
            default:
                if !wasPro { needsLicenseRevalidation = true }
            }
            return false
        } catch {
            licenseActionMessage = error.localizedDescription
            return false
        }
    }

    /// Libera este Mac de la licencia (queda disponible para otro equipo en Polar).
    @discardableResult
    func deactivateLicense() async -> Bool {
        guard !isLicenseBusy else { return false }
        isLicenseBusy = true
        licenseActionMessage = nil
        defer { isLicenseBusy = false }
        do {
            try await LicenseManager.deactivateStoredLicense()
            licenseInfo = nil
            needsLicenseRevalidation = false
            applyTierPreferencesForCurrentLicense()
            aireDebugLog("licencia desactivada en este Mac")
            return true
        } catch let error as LicenseError {
            licenseActionMessage = error.errorDescription
            return false
        } catch {
            licenseActionMessage = error.localizedDescription
            return false
        }
    }

    func clearLicenseActionMessage() {
        licenseActionMessage = nil
    }

    /// Comprobación silenciosa al arrancar: renueva la gracia o revoca si Polar lo indica.
    private func validateStoredLicenseOnLaunch() async {
        guard LicenseManager.hasStoredCredentials, !isLicenseBusy else { return }
        isLicenseBusy = true
        defer { isLicenseBusy = false }
        let wasPro = isPro
        do {
            let info = try await LicenseManager.validateStoredLicense()
            licenseInfo = info
            needsLicenseRevalidation = false
            if !wasPro {
                applyTierPreferencesForCurrentLicense()
            }
            aireDebugLog("licencia validada al arrancar")
        } catch let error as LicenseError {
            switch error {
            case .revoked, .licenseNotActive, .notActivated:
                licenseInfo = nil
                needsLicenseRevalidation = false
                if wasPro { applyTierPreferencesForCurrentLicense() }
                licenseActionMessage = error.errorDescription
            default:
                // Sin red o error temporal: si la gracia offline sigue vigente, no se toca nada.
                needsLicenseRevalidation = !wasPro
            }
        } catch {
            needsLicenseRevalidation = !wasPro
        }
    }

    // MARK: Avisos internos

    func showToast(_ toast: ToastMessage) {
        self.toast = toast
        toastDismissTask?.cancel()
        let id = toast.id
        toastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            if !Task.isCancelled, self?.toast?.id == id {
                self?.toast = nil
            }
        }
    }

    #if AIRE_SNAPSHOTS
    /// Solo para la herramienta de desarrollo que genera capturas de la interfaz.
    func snapshotSetState(
        report: CleanupReport? = nil,
        candidate: InactiveCandidate? = nil,
        active: ActiveCleanup? = nil
    ) {
        if let report { lastCleanupReport = report }
        if let candidate { inactiveCandidate = candidate }
        if let active { activeCleanup = active }
    }

    /// Solo para la herramienta de desarrollo: sustituye el historial por una serie suave.
    func snapshotSetHistory(_ samples: [MemorySnapshot]) {
        history = samples
    }

    /// Solo para la herramienta de desarrollo: simula licencia Pro y cuota gratuita.
    func snapshotSetLicense(_ info: LicenseInfo?, freeCleansUsed: Int? = nil) {
        licenseInfo = info
        if let freeCleansUsed {
            freeCleansUsedToday = max(0, min(FreeTierPolicy.dailyQuickCleanLimit, freeCleansUsed))
        }
    }
    #endif
}
