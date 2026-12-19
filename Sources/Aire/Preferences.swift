import Foundation
import AppKit
import SwiftUI
import AireCore

enum AppAppearance: String, CaseIterable, Codable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L("System")
        case .light: return L("Parchment")
        case .dark: return L("Night")
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    var isDarkPreview: Bool {
        switch self {
        case .system: return false
        case .light: return false
        case .dark: return true
        }
    }
}

/// Pigmentos de la cabina: los cuatro colores de acento de la edición de aviación.
enum AccentOption: String, CaseIterable, Codable, Identifiable {
    case laton
    case carmesi
    case patina
    case cielo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .laton: return L("Brass")
        case .carmesi: return L("Crimson")
        case .patina: return L("Patina")
        case .cielo: return L("Sky")
        }
    }
}

/// Ajustes persistentes de Aire. Cada cambio se guarda al instante en UserDefaults
/// y notifica al modelo para que la barra de menús y los temporizadores se adapten.
@MainActor
final class Preferences: ObservableObject {
    enum Key: String {
        case menuBarDisplay = "aire.menuBarDisplay"
        case showMenuBarIcon = "aire.showMenuBarIcon"
        case refreshInterval = "aire.refreshInterval"
        case compactMode = "aire.compactMode"
        case appearance = "aire.appearance"
        case accent = "aire.accent"
        case autoRefreshEnabled = "aire.autoRefreshEnabled"
        case autoRefreshThreshold = "aire.autoRefreshThreshold"
        case criticalThreshold = "aire.criticalThreshold"
        case notificationsEnabled = "aire.notificationsEnabled"
        case inactiveAlertsEnabled = "aire.inactiveAlertsEnabled"
        case inactivityMinutes = "aire.inactivityMinutes"
        case inactiveMinMemoryMB = "aire.inactiveMinMemoryMB"
        case ignoredBundleIDs = "aire.ignoredBundleIDs"
        case hotkeyEnabled = "aire.hotkeyEnabled"
        case language = "aire.language"
    }

    static let defaultRefreshInterval: Double = 3
    static let defaultAutoThreshold: Double = 10
    static let defaultCriticalThreshold: Double = 5
    static let defaultInactivityMinutes: Double = 15
    static let defaultInactiveMinMemoryMB: Double = 250

    private let defaults: UserDefaults

    /// Se invoca después de cualquier cambio, ya con la propiedad actualizada.
    var onChange: (() -> Void)?

    @Published var menuBarDisplay: MenuBarDisplayMode {
        didSet { defaults.set(menuBarDisplay.rawValue, forKey: Key.menuBarDisplay.rawValue); notifyChange() }
    }
    @Published var showMenuBarIcon: Bool {
        didSet { defaults.set(showMenuBarIcon, forKey: Key.showMenuBarIcon.rawValue); notifyChange() }
    }
    @Published var refreshInterval: Double {
        didSet { defaults.set(refreshInterval, forKey: Key.refreshInterval.rawValue); notifyChange() }
    }
    @Published var compactMode: Bool {
        didSet { defaults.set(compactMode, forKey: Key.compactMode.rawValue); notifyChange() }
    }
    @Published var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance.rawValue); notifyChange() }
    }
    @Published var accent: AccentOption {
        didSet { defaults.set(accent.rawValue, forKey: Key.accent.rawValue); notifyChange() }
    }
    @Published var autoRefreshEnabled: Bool {
        didSet { defaults.set(autoRefreshEnabled, forKey: Key.autoRefreshEnabled.rawValue); notifyChange() }
    }
    @Published var autoRefreshThreshold: Double {
        didSet { defaults.set(autoRefreshThreshold, forKey: Key.autoRefreshThreshold.rawValue); notifyChange() }
    }
    @Published var criticalThreshold: Double {
        didSet { defaults.set(criticalThreshold, forKey: Key.criticalThreshold.rawValue); notifyChange() }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Key.notificationsEnabled.rawValue); notifyChange() }
    }
    @Published var inactiveAlertsEnabled: Bool {
        didSet { defaults.set(inactiveAlertsEnabled, forKey: Key.inactiveAlertsEnabled.rawValue); notifyChange() }
    }
    @Published var inactivityMinutes: Double {
        didSet { defaults.set(inactivityMinutes, forKey: Key.inactivityMinutes.rawValue); notifyChange() }
    }
    @Published var inactiveMinMemoryMB: Double {
        didSet { defaults.set(inactiveMinMemoryMB, forKey: Key.inactiveMinMemoryMB.rawValue); notifyChange() }
    }
    @Published var ignoredBundleIDs: [String] {
        didSet { defaults.set(ignoredBundleIDs, forKey: Key.ignoredBundleIDs.rawValue); notifyChange() }
    }
    @Published var hotkeyEnabled: Bool {
        didSet { defaults.set(hotkeyEnabled, forKey: Key.hotkeyEnabled.rawValue); notifyChange() }
    }
    @Published var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Key.language.rawValue)
            L10n.language = language
            notifyChange()
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedLanguage = AppLanguage(rawValue: defaults.string(forKey: Key.language.rawValue) ?? "") ?? .system
        L10n.language = storedLanguage
        defaults.register(defaults: [
            Key.showMenuBarIcon.rawValue: true,
            Key.refreshInterval.rawValue: Self.defaultRefreshInterval,
            Key.compactMode.rawValue: false,
            // Las funciones del copiloto (auto-limpieza y alertas) son Pro: empiezan desactivadas
            // en el plan gratuito y se activan con los valores recomendados al estrenar licencia.
            Key.autoRefreshEnabled.rawValue: false,
            Key.autoRefreshThreshold.rawValue: Self.defaultAutoThreshold,
            Key.criticalThreshold.rawValue: Self.defaultCriticalThreshold,
            Key.notificationsEnabled.rawValue: false,
            Key.inactiveAlertsEnabled.rawValue: false,
            Key.inactivityMinutes.rawValue: Self.defaultInactivityMinutes,
            Key.inactiveMinMemoryMB.rawValue: Self.defaultInactiveMinMemoryMB,
            Key.hotkeyEnabled.rawValue: true
        ])

        menuBarDisplay = MenuBarDisplayMode(rawValue: defaults.string(forKey: Key.menuBarDisplay.rawValue) ?? "") ?? .percentage
        showMenuBarIcon = defaults.bool(forKey: Key.showMenuBarIcon.rawValue)
        refreshInterval = defaults.double(forKey: Key.refreshInterval.rawValue)
        compactMode = defaults.bool(forKey: Key.compactMode.rawValue)
        appearance = AppAppearance(rawValue: defaults.string(forKey: Key.appearance.rawValue) ?? "") ?? .system
        accent = AccentOption(rawValue: defaults.string(forKey: Key.accent.rawValue) ?? "") ?? .laton
        autoRefreshEnabled = defaults.bool(forKey: Key.autoRefreshEnabled.rawValue)
        autoRefreshThreshold = defaults.double(forKey: Key.autoRefreshThreshold.rawValue)
        criticalThreshold = defaults.double(forKey: Key.criticalThreshold.rawValue)
        notificationsEnabled = defaults.bool(forKey: Key.notificationsEnabled.rawValue)
        inactiveAlertsEnabled = defaults.bool(forKey: Key.inactiveAlertsEnabled.rawValue)
        inactivityMinutes = defaults.double(forKey: Key.inactivityMinutes.rawValue)
        inactiveMinMemoryMB = defaults.double(forKey: Key.inactiveMinMemoryMB.rawValue)
        ignoredBundleIDs = defaults.stringArray(forKey: Key.ignoredBundleIDs.rawValue) ?? []
        hotkeyEnabled = defaults.bool(forKey: Key.hotkeyEnabled.rawValue)
        language = storedLanguage

        // Sanea valores de versiones anteriores o ediciones manuales.
        refreshInterval = Self.sanitizeInterval(refreshInterval)
        autoRefreshThreshold = min(max(autoRefreshThreshold, 5), 30)
        criticalThreshold = min(max(criticalThreshold, 2), min(15, autoRefreshThreshold))
        inactivityMinutes = min(max(inactivityMinutes, 5), 60)
        inactiveMinMemoryMB = min(max(inactiveMinMemoryMB, 100), 2000)
    }

    private func notifyChange() {
        onChange?()
    }

    private static func sanitizeInterval(_ value: Double) -> Double {
        let allowed: [Double] = [2, 3, 5, 10]
        return allowed.min(by: { abs($0 - value) < abs($1 - value) }) ?? defaultRefreshInterval
    }

    var warningThreshold: Double {
        autoRefreshThreshold
    }

    var ignoredKeySet: Set<String> {
        Set(ignoredBundleIDs)
    }

    func addIgnored(_ bundleID: String) {
        guard !bundleID.isEmpty, !ignoredBundleIDs.contains(bundleID) else { return }
        ignoredBundleIDs.append(bundleID)
    }

    func removeIgnored(_ bundleID: String) {
        ignoredBundleIDs.removeAll { $0 == bundleID }
    }

    func reset() {
        menuBarDisplay = .percentage
        showMenuBarIcon = true
        refreshInterval = Self.defaultRefreshInterval
        compactMode = false
        appearance = .system
        accent = .laton
        autoRefreshEnabled = false
        autoRefreshThreshold = Self.defaultAutoThreshold
        criticalThreshold = Self.defaultCriticalThreshold
        notificationsEnabled = false
        inactiveAlertsEnabled = false
        inactivityMinutes = Self.defaultInactivityMinutes
        inactiveMinMemoryMB = Self.defaultInactiveMinMemoryMB
        ignoredBundleIDs = []
        hotkeyEnabled = true
    }

    /// Valores de cabina del plan gratuito: sin las funciones Pro activadas.
    func enforceFreeTierDefaults() {
        menuBarDisplay = .percentage
        showMenuBarIcon = true
        compactMode = false
        appearance = .system
        accent = .laton
        autoRefreshEnabled = false
        notificationsEnabled = false
        inactiveAlertsEnabled = false
        ignoredBundleIDs = []
    }

    /// Al estrenar una licencia Pro se activan una sola vez los ajustes recomendados del copiloto.
    func applyProWelcomeDefaultsIfNeeded() {
        let key = "aire.pro.welcomeDefaultsApplied"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        autoRefreshEnabled = true
        autoRefreshThreshold = Self.defaultAutoThreshold
        criticalThreshold = Self.defaultCriticalThreshold
        inactiveAlertsEnabled = true
        notificationsEnabled = true
        inactivityMinutes = Self.defaultInactivityMinutes
        inactiveMinMemoryMB = Self.defaultInactiveMinMemoryMB
    }
}
