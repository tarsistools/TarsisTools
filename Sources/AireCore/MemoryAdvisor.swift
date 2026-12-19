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
                detail = "El swap ya usa \(MemoryFormat.bytes(snapshot.swapUsed)). Cerrá las apps que no necesites para evitar que todo vaya más lento."
            } else {
                detail = "Queda muy poca memoria disponible. Cerrá las apps que no estés usando; macOS ya está comprimiendo datos para mantener el ritmo."
            }
            return MemoryInsight(
                title: "Es momento de liberar espacio",
                message: detail,
                systemImage: "exclamationmark.triangle.fill",
                tone: .critical
            )
        }

        if severity == .warning {
            let detail: String
            if let topApp, topApp.idleSeconds != nil, !topApp.isActive {
                detail = "\(topApp.name) está inactiva y usa \(MemoryFormat.bytes(topApp.footprint)). Cerrarla es la forma más rápida de recuperar margen."
            } else if largeSwap {
                detail = "El swap usa \(MemoryFormat.bytes(snapshot.swapUsed)). Si notas lentitud, cerrá las apps en segundo plano que no necesites."
            } else {
                detail = "La memoria disponible está baja (\(MemoryFormat.bytes(snapshot.available))). Revisá las apps con más consumo antes de que haga falta swap."
            }
            return MemoryInsight(
                title: "La memoria está justa",
                message: detail,
                systemImage: "gauge.medium",
                tone: .warning
            )
        }

        if largeSwap {
            return MemoryInsight(
                title: "El swap está trabajando",
                message: "Hay \(MemoryFormat.bytes(snapshot.swapUsed)) en swap. macOS lo usa como red de seguridad; si todo va bien, no hace falta hacer nada.",
                systemImage: "internaldrive",
                tone: .neutral
            )
        }

        if largeCompression && snapshot.availableFraction < 0.30 {
            return MemoryInsight(
                title: "Mucha memoria comprimida",
                message: "Hay \(MemoryFormat.bytes(snapshot.compressed)) comprimidos. Cerrar una app inactiva puede ayudar a que el sistema trabaje menos.",
                systemImage: "rectangle.compress.vertical",
                tone: .neutral
            )
        }

        if let topApp, total > 0, Double(topApp.footprint) / total >= 0.25, !topApp.isActive {
            return MemoryInsight(
                title: "\(topApp.name) acapara la atención",
                message: "Usa \(MemoryFormat.bytes(topApp.footprint)), aproximadamente el \(Int((Double(topApp.footprint) / total * 100).rounded())) % de tu RAM, y está inactiva.",
                systemImage: "app.dashed",
                tone: .neutral
            )
        }

        return MemoryInsight(
            title: "Todo en orden",
            message: "macOS está administrando bien la memoria. La caché acelera tus apps; no hace falta forzarla.",
            systemImage: "checkmark.seal.fill",
            tone: .positive
        )
    }
}
