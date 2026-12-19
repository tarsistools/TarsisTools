import Foundation

/// Calcula la severidad visible combinando la señal del kernel con los umbrales
/// configurados por el usuario. Se usa un único lugar para que la barra de menús,
/// el gauge, las alertas y la limpieza automática siempre coincidan.
public enum PressureEvaluator {
    public static func severity(
        for snapshot: MemorySnapshot,
        warningAvailablePercent: Double,
        criticalAvailablePercent: Double
    ) -> MemoryPressureLevel {
        let critical = min(max(criticalAvailablePercent, 0), 100)
        let warning = max(min(max(warningAvailablePercent, 0), 100), critical)

        if snapshot.kernelPressure == .critical || snapshot.availablePercent <= critical {
            return .critical
        }
        if snapshot.kernelPressure == .warning || snapshot.availablePercent <= warning {
            return .warning
        }
        return .normal
    }
}

public struct AutoRefreshPolicy: Equatable, Sendable {
    public var enabled: Bool
    public var availableThresholdPercent: Double
    public var cooldown: TimeInterval

    public init(enabled: Bool, availableThresholdPercent: Double = 10, cooldown: TimeInterval = 300) {
        self.enabled = enabled
        self.availableThresholdPercent = min(max(availableThresholdPercent, 1), 50)
        self.cooldown = cooldown
    }

    public func shouldRefresh(
        snapshot: MemorySnapshot,
        now: Date,
        lastAttempt: Date?,
        isBusy: Bool
    ) -> Bool {
        guard enabled, !isBusy else { return false }
        guard snapshot.availablePercent <= availableThresholdPercent || snapshot.kernelPressure == .critical else {
            return false
        }
        if let lastAttempt, now.timeIntervalSince(lastAttempt) < cooldown {
            return false
        }
        return true
    }
}

public struct InactiveSelectionPolicy: Equatable, Sendable {
    public var minimumFootprint: UInt64
    public var ignoredKeys: Set<String>
    public var protectedKeys: Set<String>

    public init(
        minimumFootprint: UInt64 = 150 * 1024 * 1024,
        ignoredKeys: Set<String> = [],
        protectedKeys: Set<String> = []
    ) {
        self.minimumFootprint = minimumFootprint
        self.ignoredKeys = ignoredKeys
        self.protectedKeys = protectedKeys
    }

    public func candidates(from apps: [(key: String, name: String, footprint: UInt64, isActive: Bool)]) -> [(key: String, name: String, footprint: UInt64)] {
        apps.filter { app in
            !app.isActive
                && app.footprint >= minimumFootprint
                && !ignoredKeys.contains(app.key)
                && !protectedKeys.contains(app.key)
        }
        .map { (key: $0.key, name: $0.name, footprint: $0.footprint) }
        .sorted {
            if $0.footprint == $1.footprint { return $0.key < $1.key }
            return $0.footprint > $1.footprint
        }
    }
}
