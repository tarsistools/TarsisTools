import Foundation

/// Qué texto acompaña al icono en la barra de menús.
public enum MenuBarDisplayMode: String, Codable, Sendable, CaseIterable {
    case percentage
    case used
    case available
    case iconOnly

    public var title: String {
        switch self {
        case .percentage: return L("Percentage used")
        case .used: return L("Memory used")
        case .available: return L("Memory available")
        case .iconOnly: return L("Icon only")
        }
    }

    public var example: String {
        switch self {
        case .percentage: return MemoryFormat.percent(0.68)
        case .used: return String(format: "%.1f GB", locale: L10n.locale, 16.3)
        case .available: return String(format: "%.1f GB", locale: L10n.locale, 7.6)
        case .iconOnly: return "—"
        }
    }

    public func text(for snapshot: MemorySnapshot) -> String {
        switch self {
        case .percentage:
            return "\(snapshot.usedPercentRounded) %"
        case .used:
            return MemoryFormat.bytes(snapshot.used)
        case .available:
            return MemoryFormat.bytes(snapshot.available)
        case .iconOnly:
            return ""
        }
    }
}

/// Resultado ya resuelto para pintar el ítem de la barra de menús.
public struct MenuBarPresentation: Equatable, Sendable {
    public let title: String
    public let severity: MemoryPressureLevel
    public let showIcon: Bool

    public init(title: String, severity: MemoryPressureLevel, showIcon: Bool) {
        self.title = title
        self.severity = severity
        self.showIcon = showIcon
    }

    public static func make(
        snapshot: MemorySnapshot?,
        display: MenuBarDisplayMode,
        showIcon: Bool,
        warningAvailablePercent: Double,
        criticalAvailablePercent: Double
    ) -> MenuBarPresentation {
        guard let snapshot, snapshot.timestamp != .distantPast else {
            return MenuBarPresentation(
                title: display == .iconOnly ? "" : "—",
                severity: .normal,
                showIcon: true
            )
        }
        let severity = PressureEvaluator.severity(
            for: snapshot,
            warningAvailablePercent: warningAvailablePercent,
            criticalAvailablePercent: criticalAvailablePercent
        )
        return MenuBarPresentation(
            title: display.text(for: snapshot),
            severity: severity,
            showIcon: showIcon || display == .iconOnly
        )
    }
}
