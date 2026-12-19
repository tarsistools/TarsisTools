import Foundation

/// Nivel de presión de memoria tal como lo expone el kernel de macOS.
public enum MemoryPressureLevel: String, Codable, Sendable, CaseIterable {
    case normal
    case warning
    case critical

    public var severity: Int {
        switch self {
        case .normal: return 0
        case .warning: return 1
        case .critical: return 2
        }
    }

    public var title: String {
        switch self {
        case .normal: return L("Normal pressure")
        case .warning: return L("Moderate pressure")
        case .critical: return L("Critical pressure")
        }
    }

    public var shortTitle: String {
        switch self {
        case .normal: return L("Normal")
        case .warning: return L("Moderate")
        case .critical: return L("Critical")
        }
    }
}

/// Una foto inmutable del estado de la memoria física en un instante.
///
/// Las magnitudes siempre cumplen:
/// `total == used + available`, `used == app + wired + compressed` y
/// `available == cached + free`. La inicialización normaliza los valores para
/// que una lectura inconsistente del kernel nunca produzca porcentajes imposibles.
public struct MemorySnapshot: Equatable, Sendable {
    public let timestamp: Date
    public let total: UInt64
    public let used: UInt64
    public let available: UInt64
    public let app: UInt64
    public let wired: UInt64
    public let compressed: UInt64
    public let cached: UInt64
    public let free: UInt64
    public let swapTotal: UInt64
    public let swapUsed: UInt64
    /// Presión notificada por el kernel (`kern.memorystatus_vm_pressure_level`).
    public let kernelPressure: MemoryPressureLevel
    public let kernelPressureRaw: Int32
    /// Porcentaje de memoria libre que informa el kernel, si está disponible.
    public let systemFreePercent: Int?

    public init(
        timestamp: Date = Date(),
        total: UInt64,
        app: UInt64,
        wired: UInt64,
        compressed: UInt64,
        cached: UInt64,
        swapTotal: UInt64 = 0,
        swapUsed: UInt64 = 0,
        kernelPressure: MemoryPressureLevel = .normal,
        kernelPressureRaw: Int32 = 1,
        systemFreePercent: Int? = nil
    ) {
        let safeTotal = max(total, 1)
        let safeApp = min(app, safeTotal)
        let safeWired = min(wired, safeTotal - safeApp)
        let safeCompressed = min(compressed, safeTotal - safeApp - safeWired)
        let used = safeApp + safeWired + safeCompressed
        let available = safeTotal - used
        let safeCached = min(cached, available)

        self.timestamp = timestamp
        self.total = safeTotal
        self.used = used
        self.available = available
        self.app = safeApp
        self.wired = safeWired
        self.compressed = safeCompressed
        self.cached = safeCached
        self.free = available - safeCached
        self.swapTotal = swapTotal
        self.swapUsed = min(swapUsed, max(swapTotal, swapUsed))
        self.kernelPressure = kernelPressure
        self.kernelPressureRaw = kernelPressureRaw
        self.systemFreePercent = systemFreePercent.map { min(max($0, 0), 100) }
    }

    public var usedFraction: Double {
        Double(used) / Double(total)
    }

    public var availableFraction: Double {
        Double(available) / Double(total)
    }

    public var usedPercent: Double {
        usedFraction * 100
    }

    public var availablePercent: Double {
        availableFraction * 100
    }

    public var usedPercentRounded: Int {
        Int(usedPercent.rounded())
    }

    public var availablePercentRounded: Int {
        Int(availablePercent.rounded())
    }

    public var swapFraction: Double {
        guard swapTotal > 0 else { return 0 }
        return min(1, Double(swapUsed) / Double(swapTotal))
    }

    /// Una foto vacía y válida para el primer arranque antes de la primera lectura.
    public static let zero = MemorySnapshot(
        timestamp: .distantPast,
        total: 1,
        app: 0,
        wired: 0,
        compressed: 0,
        cached: 0
    )
}

/// Resumen ligero de una app para que el asesor de memoria no dependa de AppKit.
public struct AppMemorySummary: Equatable, Sendable {
    public let name: String
    public let footprint: UInt64
    public let isActive: Bool
    public let idleSeconds: TimeInterval?

    public init(name: String, footprint: UInt64, isActive: Bool, idleSeconds: TimeInterval? = nil) {
        self.name = name
        self.footprint = footprint
        self.isActive = isActive
        self.idleSeconds = idleSeconds
    }
}
