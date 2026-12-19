import Foundation

public struct AppObservation: Equatable, Sendable {
    public let key: String
    public let name: String
    public let footprint: UInt64
    public let isActive: Bool

    public init(key: String, name: String, footprint: UInt64, isActive: Bool) {
        self.key = key
        self.name = name
        self.footprint = footprint
        self.isActive = isActive
    }
}

public struct InactivityPolicy: Equatable, Sendable {
    public var threshold: TimeInterval
    public var minimumFootprint: UInt64
    public var ignoredKeys: Set<String>

    public init(threshold: TimeInterval, minimumFootprint: UInt64, ignoredKeys: Set<String> = []) {
        self.threshold = threshold
        self.minimumFootprint = minimumFootprint
        self.ignoredKeys = ignoredKeys
    }
}

public struct InactiveCandidate: Equatable, Sendable, Identifiable {
    public var id: String { key }
    public let key: String
    public let name: String
    public let footprint: UInt64
    public let idleSeconds: TimeInterval

    public init(key: String, name: String, footprint: UInt64, idleSeconds: TimeInterval) {
        self.key = key
        self.name = name
        self.footprint = footprint
        self.idleSeconds = idleSeconds
    }
}

/// Detecta apps que permanecen inactivas el tiempo suficiente y consumen memoria
/// relevante. La inactividad se mide desde que Aire observa la app inactiva (o desde
/// que dejó de estar activa), nunca desde su fecha de lanzamiento, para no generar
/// falsos positivos con apps recién abiertas.
public struct InactivityDetector: Equatable, Sendable {
    /// Instante desde el que cada app está inactiva, indexado por su clave estable.
    public private(set) var idleSince: [String: Date] = [:]

    public init() {}

    /// Marca una app como activa (por ejemplo al recibir `didActivateApplication`).
    public mutating func markActive(key: String) {
        idleSince[key] = nil
    }

    /// Elimina el seguimiento de una app que ya no está en ejecución.
    public mutating func markTerminated(key: String) {
        idleSince[key] = nil
    }

    public mutating func reset() {
        idleSince.removeAll()
    }

    /// Segundos que lleva inactiva una app, o `nil` si está activa o no se conoce.
    public func idleSeconds(for key: String, now: Date) -> TimeInterval? {
        guard let since = idleSince[key] else { return nil }
        return max(0, now.timeIntervalSince(since))
    }

    /// Actualiza el estado con una nueva foto de apps y devuelve las candidatas a alerta,
    /// ordenadas de mayor a menor consumo.
    public mutating func update(
        observations: [AppObservation],
        now: Date,
        policy: InactivityPolicy
    ) -> [InactiveCandidate] {
        let currentKeys = Set(observations.map(\.key))
        idleSince = idleSince.filter { currentKeys.contains($0.key) }

        var candidates: [InactiveCandidate] = []
        candidates.reserveCapacity(observations.count)

        for app in observations {
            if app.isActive {
                idleSince[app.key] = nil
                continue
            }
            let since = idleSince[app.key] ?? now
            idleSince[app.key] = since
            let idle = max(0, now.timeIntervalSince(since))
            guard !policy.ignoredKeys.contains(app.key),
                  app.footprint >= policy.minimumFootprint,
                  idle >= policy.threshold else { continue }
            candidates.append(
                InactiveCandidate(
                    key: app.key,
                    name: app.name,
                    footprint: app.footprint,
                    idleSeconds: idle
                )
            )
        }

        return candidates.sorted {
            if $0.footprint == $1.footprint { return $0.key < $1.key }
            return $0.footprint > $1.footprint
        }
    }
}
