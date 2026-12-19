import Foundation

public enum InsightTone: String, Sendable, Equatable {
    case positive
    case neutral
    case warning
    case critical
}

public struct MemoryInsight: Equatable, Sendable {
    public let title: String
    public let message: String
    public let systemImage: String
    public let tone: InsightTone

    public init(title: String, message: String, systemImage: String, tone: InsightTone) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.tone = tone
    }
}

/// Convierte métricas en una recomendación breve y accionable.
///
/// La idea es no alarmar por algo normal: macOS usa la RAM libre como caché y
/// comprimir un poco es parte de su funcionamiento. Solo se avisa cuando hay una
/// señal que el usuario pueda mejorar cerrando apps.
public enum MemoryAdvisor {
    public static func insight(
        for snapshot: MemorySnapshot,
        severity: MemoryPressureLevel,
        topApp: AppMemorySummary? = nil
    ) -> MemoryInsight {
        let total = Double(snapshot.total)
        let swapFraction = snapshot.swapTotal > 0 ? Double(snapshot.swapUsed) / total : 0
        let compressedFraction = Double(snapshot.compressed) / total
        let largeSwap = snapshot.swapUsed >= 1_500_000_000 || swapFraction >= 0.08
        let largeCompression = compressedFraction >= 0.20

        if severity == .critical {
            let detail: String
            if largeSwap {
                detail = L("Swap is already using %@. Close the apps you don't need so everything doesn't slow down.", MemoryFormat.bytes(snapshot.swapUsed))
            } else {
                detail = L("Very little memory is available. Close apps you aren't using; macOS is already compressing data to keep up.")
            }
            return MemoryInsight(
                title: L("Time to free up space"),
                message: detail,
                systemImage: "exclamationmark.triangle.fill",
                tone: .critical
            )
        }

        if severity == .warning {
            let detail: String
            if let topApp, topApp.idleSeconds != nil, !topApp.isActive {
                detail = L("%@ is idle and uses %@. Closing it is the fastest way to regain headroom.", topApp.name, MemoryFormat.bytes(topApp.footprint))
            } else if largeSwap {
                detail = L("Swap is using %@. If you notice slowdowns, close background apps you don't need.", MemoryFormat.bytes(snapshot.swapUsed))
            } else {
                detail = L("Available memory is low (%@). Review the apps using the most memory before swap is needed.", MemoryFormat.bytes(snapshot.available))
            }
            return MemoryInsight(
                title: L("Memory is tight"),
                message: detail,
                systemImage: "gauge.medium",
                tone: .warning
            )
        }

        if largeSwap {
            return MemoryInsight(
                title: L("Swap is working"),
                message: L("There is %@ in swap. macOS uses it as a safety net; if everything runs fine, no action is needed.", MemoryFormat.bytes(snapshot.swapUsed)),
                systemImage: "internaldrive",
                tone: .neutral
            )
        }

        if largeCompression && snapshot.availableFraction < 0.30 {
            return MemoryInsight(
                title: L("Lots of compressed memory"),
                message: L("There is %@ compressed. Closing an idle app can help the system work less.", MemoryFormat.bytes(snapshot.compressed)),
                systemImage: "rectangle.compress.vertical",
                tone: .neutral
            )
        }

        if let topApp, total > 0, Double(topApp.footprint) / total >= 0.25, !topApp.isActive {
            return MemoryInsight(
                title: L("%@ is hogging the spotlight", topApp.name),
                message: L("It uses %@, about %ld %% of your RAM, and it is idle.", MemoryFormat.bytes(topApp.footprint), Int((Double(topApp.footprint) / total * 100).rounded())),
                systemImage: "app.dashed",
                tone: .neutral
            )
        }

        return MemoryInsight(
            title: L("All clear"),
            message: L("macOS is managing memory well. Cache speeds up your apps; there is no need to force it."),
            systemImage: "checkmark.seal.fill",
            tone: .positive
        )
    }
}
