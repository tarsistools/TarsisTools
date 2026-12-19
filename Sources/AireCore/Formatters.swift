import Foundation

/// Formateo de magnitudes de memoria adaptado al idioma activo de Aire.
public enum MemoryFormat {
    public static var locale: Locale { L10n.locale }

    private static let kibibyte: UInt64 = 1024
    private static let mebibyte: UInt64 = 1024 * 1024
    private static let gibibyte: UInt64 = 1024 * 1024 * 1024

    /// Formatea bytes usando unidades binarias (las mismas que muestra Actividad Monitor).
    /// Ejemplos: `7,6 GB` en español, `7.6 GB` en inglés, `24 GB`, `512 MB`, `0 MB`.
    public static func bytes(_ value: UInt64, forceDecimal: Bool = false) -> String {
        let number = Double(value)
        if value >= gibibyte {
            let gigabytes = number / Double(gibibyte)
            let isWhole = abs(gigabytes.rounded() - gigabytes) < 0.04
            if isWhole && !forceDecimal {
                return String(format: "%.0f GB", locale: locale, gigabytes)
            }
            if gigabytes >= 100 {
                return String(format: "%.0f GB", locale: locale, gigabytes)
            }
            return String(format: "%.1f GB", locale: locale, roundHalfUp(gigabytes, decimals: 1))
        }
        if value >= mebibyte {
            let megabytes = (number / Double(mebibyte)).rounded()
            return String(format: "%.0f MB", locale: locale, megabytes)
        }
        if value >= kibibyte {
            let kilobytes = (number / Double(kibibyte)).rounded()
            return String(format: "%.0f KB", locale: locale, kilobytes)
        }
        if value == 0 { return "0 MB" }
        return "\(value) B"
    }

    /// Igual que `bytes`, pero redondea siempre a una décima en GB para valores pequeños.
    public static func preciseBytes(_ value: UInt64) -> String {
        bytes(value, forceDecimal: value > 0 && value < gibibyte)
    }

    /// Diferencia con signo, por ejemplo `+1,2 GB` o `−320 MB`.
    public static func delta(_ value: Int64) -> String {
        let magnitude = UInt64(abs(value))
        if magnitude < mebibyte {
            return "0 MB"
        }
        let sign = value >= 0 ? "+" : "−"
        return sign + bytes(magnitude)
    }

    public static func percent(_ fraction: Double, decimals: Int = 0) -> String {
        percentValue(max(0, min(1, fraction)) * 100, decimals: decimals)
    }

    public static func percentValue(_ percent: Double, decimals: Int = 0) -> String {
        let clamped = max(0, min(100, percent))
        let rounded = roundHalfUp(clamped, decimals: decimals)
        if decimals == 0 {
            return String(format: "%.0f %%", locale: locale, rounded)
        }
        return String(format: "%.\(decimals)f %%", locale: locale, rounded)
    }

    /// Redondeo comercial (0,5 hacia arriba), independiente del modo bancario de `String(format:)`.
    private static func roundHalfUp(_ value: Double, decimals: Int) -> Double {
        guard decimals > 0 else { return value.rounded(.toNearestOrAwayFromZero) }
        let scale = pow(10.0, Double(decimals))
        return (value * scale + 1e-9).rounded(.toNearestOrAwayFromZero) / scale
    }

    /// "8 min", "1 h 12 min", "45 s" con las unidades del idioma activo.
    public static func duration(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 60 { return L("%ld s", total) }
        let minutes = total / 60
        if minutes < 60 { return L("%ld min", minutes) }
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if remainingMinutes == 0 { return L("%ld h", hours) }
        return L("%ld h %ld min", hours, remainingMinutes)
    }

    /// Describe una inactividad: "Inactiva hace 12 min", "Inactiva hace unos segundos".
    public static func inactivity(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 60 { return L("Inactive for a few seconds") }
        return L("Inactive for %@", duration(seconds: TimeInterval(total)))
    }

    public static func relativeUpdate(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 2 { return L("Updated just now") }
        return L("Updated %ld s ago", total)
    }
}
