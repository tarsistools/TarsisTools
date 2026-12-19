import SwiftUI
import AppKit
import AireCore

// MARK: - Colores

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    /// Color que se adapta automáticamente a la apariencia efectiva de la ventana.
    init(light: UInt32, dark: UInt32, opacity: Double = 1) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light, alpha: opacity)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

/// Paleta de la «Edición Piloto»: pergamino, tinta azul noche, latón, óxido y pátina.
/// Todos los colores responden a la apariencia efectiva (día pergamino / noche de cabina).
enum Theme {
    static let background = Color(light: 0xEDE1C8, dark: 0x08131C)
    static let backgroundElevated = Color(light: 0xF4EAD5, dark: 0x0B1A25)
    static let surface = Color(light: 0xFBF5E6, dark: 0x102330)
    static let surfaceRaised = Color(light: 0xFFFBF0, dark: 0x162D3C)
    static let surfaceMuted = Color(light: 0xE9DBBD, dark: 0x1A3343)
    static let hover = Color(light: 0xE2D2B0, dark: 0x203D4E)
    static let border = Color(light: 0xC7B184, dark: 0x2D4B5B)
    static let borderStrong = Color(light: 0x9B8254, dark: 0x4C6A77)
    static let track = Color(light: 0xD9C8A5, dark: 0x213D4C)

    static let textPrimary = Color(light: 0x14222D, dark: 0xF4E7CC)
    static let textSecondary = Color(light: 0x4B5660, dark: 0xBFC1B3)
    static let textTertiary = Color(light: 0x7A7465, dark: 0x8C9C98)
    static let textOnAccent = Color(light: 0xFFF7E4, dark: 0x1B1408)

    /// Colores fijos de la marca (no cambian con el acento elegido).
    static let paper = Color(light: 0xF8EFD9, dark: 0xF3E8D1)
    static let brass = Color(light: 0xA57427, dark: 0xD8AE63)
    static let brassBright = Color(light: 0xD0A252, dark: 0xEDCE8F)
    static let brassInk = Color(light: 0x2B1C07, dark: 0x1C1405)
    static let oxblood = Color(light: 0x7C261E, dark: 0xD36B5A)
    static let oxbloodDeep = Color(light: 0x4F1611, dark: 0x2A1210)
    static let patina = Color(light: 0x256A63, dark: 0x5DB7AA)
    static let inkNavy = Color(light: 0x132431, dark: 0xF4E7CC)

    static let success = Color(light: 0x2B6D5B, dark: 0x69C4AA)
    static let warning = Color(light: 0x9A5A0B, dark: 0xE8B25B)
    static let danger = Color(light: 0x912C24, dark: 0xE27C6E)
    static let info = Color(light: 0x2B607F, dark: 0x7EB6D3)

    static let segmentAppsFallback = Color(light: 0x2F756D, dark: 0x5DB7AA)
    static let segmentWired = Color(light: 0x6C5A85, dark: 0xA695C4)
    static let segmentCompressed = Color(light: 0xA36A1E, dark: 0xE9B25B)
    static let segmentCached = Color(light: 0x4B82A0, dark: 0x82B8D2)
    static let segmentFree = Color(light: 0xD6C6A4, dark: 0x2C4654)

    /// Emblema de la app: granate profundo con alas de latón.
    static let brandGradient = LinearGradient(
        colors: [Color(hex: 0x7A241C), Color(hex: 0x3A1412), Color(hex: 0x102230)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func pressureColor(_ level: MemoryPressureLevel) -> Color {
        switch level {
        case .normal: return success
        case .warning: return warning
        case .critical: return danger
        }
    }

    static func pressureSoftColor(_ level: MemoryPressureLevel) -> Color {
        switch level {
        case .normal: return success.opacity(0.14)
        case .warning: return warning.opacity(0.15)
        case .critical: return danger.opacity(0.15)
        }
    }

    static func toneColor(_ tone: InsightTone, accent: AccentOption) -> Color {
        switch tone {
        case .positive: return success
        case .neutral: return accent.primary
        case .warning: return warning
        case .critical: return danger
        }
    }

    static func ringColors(severity: MemoryPressureLevel, accent: AccentOption, working: Bool = false) -> [Color] {
        if working { return accent.ringColors }
        switch severity {
        case .normal: return accent.ringColors
        case .warning: return [Color(light: 0xC7933D, dark: 0xF5CC7E), warning]
        case .critical: return [Color(light: 0xB24033, dark: 0xF29A8C), danger]
        }
    }
}

extension AccentOption {
    /// Color principal para trazos, gráficas y el aro del altímetro.
    var primary: Color {
        switch self {
        case .laton: return Color(light: 0x9E6A1E, dark: 0xE0B25A)
        case .carmesi: return Color(light: 0x8E2F25, dark: 0xDA7A69)
        case .patina: return Color(light: 0x236A63, dark: 0x58B9AC)
        case .cielo: return Color(light: 0x33698B, dark: 0x7DB9D8)
        }
    }

    var secondary: Color {
        switch self {
        case .laton: return Color(light: 0xD2A353, dark: 0xF2CE86)
        case .carmesi: return Color(light: 0xC05A49, dark: 0xEFA394)
        case .patina: return Color(light: 0x559D94, dark: 0x84D8CD)
        case .cielo: return Color(light: 0x6BA7C5, dark: 0xAAD6EA)
        }
    }

    var deep: Color {
        switch self {
        case .laton: return Color(light: 0x6B450B, dark: 0xB3832D)
        case .carmesi: return Color(light: 0x5D1913, dark: 0x9E4335)
        case .patina: return Color(light: 0x123F3B, dark: 0x2D7E74)
        case .cielo: return Color(light: 0x1C4259, dark: 0x4B90B2)
        }
    }

    /// Relleno de botones principales (con contraste suficiente para texto crema).
    var buttonTop: Color {
        switch self {
        case .laton: return Color(light: 0x7D5415, dark: 0xC79A47)
        case .carmesi: return Color(light: 0x7A241C, dark: 0xB85646)
        case .patina: return Color(light: 0x1F5A54, dark: 0x2C7A71)
        case .cielo: return Color(light: 0x2B5C7A, dark: 0x397A9B)
        }
    }

    var buttonBottom: Color {
        switch self {
        case .laton: return Color(light: 0x5B3A09, dark: 0xA5782C)
        case .carmesi: return Color(light: 0x53140F, dark: 0x8C382C)
        case .patina: return Color(light: 0x123E3A, dark: 0x1E5B54)
        case .cielo: return Color(light: 0x173B51, dark: 0x285C76)
        }
    }

    var onAccent: Color {
        switch self {
        case .laton: return Color(light: 0xFFF7E4, dark: 0x1B1408)
        default: return Color(light: 0xFFF7E4, dark: 0xFDF3DF)
        }
    }

    var ringColors: [Color] {
        [secondary, primary, deep]
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [buttonTop, buttonBottom], startPoint: .top, endPoint: .bottom)
    }

    var swatchGradient: LinearGradient {
        LinearGradient(colors: [secondary, primary, deep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Tipografía de época (Futura 1927 · Copperplate · Baskerville · Avenir Next)

extension Font {
    /// Titulares de cartel y cifras de instrumentos: Futura, geométrica de 1927.
    static func aireDisplay(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom("Futura", size: size).weight(weight)
    }

    /// Rótulos, botones y etiquetas de cabina en Futura.
    static func aireLabel(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .custom("Futura", size: size).weight(weight)
    }

    /// Texto grabado en placas metálicas: Copperplate.
    static func aireEngraved(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Copperplate", size: size).weight(weight)
    }

    /// Serif editorial para lemas y mensajes con acento de cartel: Baskerville.
    static func aireEditorial(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Baskerville", size: size).weight(weight)
    }

    /// Texto de lectura: Avenir Next.
    static func aireBody(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Avenir Next", size: size).weight(weight)
    }

    /// Números de instrumentos: Futura con cifras monoespaciadas.
    static func aireData(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom("Futura", size: size).weight(weight).monospacedDigit()
    }
}

// MARK: - Tarjetas, marcos y fondos

extension View {
    /// Tarjeta de boleto: doble filete (tinta + latón) y esquinas suaves.
    func cardStyle(padding: CGFloat = 14, cornerRadius: CGFloat = 11, fill: Color = Theme.surface) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.035), Color.clear, Color.black.opacity(0.03)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1.1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(cornerRadius - 4, 2), style: .continuous)
                    .strokeBorder(Theme.brass.opacity(0.34), lineWidth: 0.6)
                    .padding(3.5)
                    .allowsHitTesting(false)
            )
    }

    func hoverHighlight(_ hovering: Bool, radius: CGFloat = 9, color: Color = Theme.hover) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(hovering ? color : Color.clear)
        )
    }
}

/// Fondo de cartel de aviación: rayos de sol, rosa de los vientos y líneas de horizonte.
struct AviationBackdrop: View {
    var intensity: Double = 1.0

    var body: some View {
        Canvas { context, size in
            let raysOrigin = CGPoint(x: size.width * 0.5, y: -size.height * 0.16)
            let maxRadius = max(size.width, size.height) * 1.45
            let rayCount = 26
            for index in 0..<rayCount {
                let angle = Double.pi * (Double(index) / Double(rayCount - 1))
                let dx = CGFloat(cos(angle)) * maxRadius
                let dy = CGFloat(sin(angle)) * maxRadius
                var path = Path()
                path.move(to: raysOrigin)
                path.addLine(to: CGPoint(x: raysOrigin.x + dx, y: raysOrigin.y + dy))
                let even = index % 2 == 0
                context.stroke(
                    path,
                    with: .color(Theme.oxblood.opacity((even ? 0.045 : 0.02) * intensity)),
                    lineWidth: even ? 1.4 : 0.7
                )
            }

            // Rosa de los vientos en el cuadrante inferior derecho.
            let center = CGPoint(x: size.width * 0.88, y: size.height * 0.86)
            let radii: [CGFloat] = [52, 88, 126, 170]
            for (index, radius) in radii.enumerated() {
                let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(Theme.brass.opacity((index == 0 ? 0.16 : 0.09) * intensity)),
                    lineWidth: index == 0 ? 1.1 : 0.7
                )
            }
            for index in 0..<24 {
                let angle = Double(index) * (.pi * 2 / 24)
                let inner: CGFloat = 52 + (index % 3 == 0 ? 4 : 9)
                let outer: CGFloat = index % 6 == 0 ? 126 : 168
                var tick = Path()
                tick.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                tick.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
                context.stroke(tick, with: .color(Theme.brass.opacity(0.13 * intensity)), lineWidth: index % 6 == 0 ? 1.2 : 0.7)
            }
            // Aguja principal de la rosa.
            var needle = Path()
            needle.move(to: CGPoint(x: center.x, y: center.y - 122))
            needle.addLine(to: CGPoint(x: center.x + 11, y: center.y))
            needle.addLine(to: CGPoint(x: center.x, y: center.y + 122))
            needle.addLine(to: CGPoint(x: center.x - 11, y: center.y))
            needle.closeSubpath()
            context.stroke(needle, with: .color(Theme.oxblood.opacity(0.13 * intensity)), lineWidth: 1)

            // Líneas de horizonte y ruta punteada.
            for (index, y) in [size.height * 0.74, size.height * 0.755].enumerated() {
                var line = Path()
                line.move(to: CGPoint(x: size.width * 0.04, y: y))
                line.addLine(to: CGPoint(x: size.width * 0.62, y: y - (index == 0 ? 0 : 5)))
                context.stroke(line, with: .color(Theme.brass.opacity((index == 0 ? 0.14 : 0.08) * intensity)), lineWidth: 0.8)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Filete ornamental con rombo central, para cabeceras y boletos.
struct OrnamentRule: View {
    var color: Color = Theme.brass

    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(color.opacity(0.55)).frame(height: 0.8)
            Rectangle().fill(color).frame(width: 5, height: 5).rotationEffect(.degrees(45))
            Rectangle().fill(color.opacity(0.55)).frame(height: 0.8)
        }
    }
}

// MARK: - Emblema alado

/// Emblema de Aire de TarsisTools: rondana de latón con alas escalonadas y el viento en el centro.
struct BrandMark: View {
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.19, style: .continuous)
                .fill(Theme.brandGradient)

            // Alas Art Déco: tres plumas escalonadas a cada lado.
            Canvas { context, canvas in
                let width = canvas.width
                let height = canvas.height
                let centerY = height * 0.5
                for side in [-1.0, 1.0] {
                    for row in 0..<3 {
                        let yTop = centerY - height * 0.17 + CGFloat(row) * height * 0.12
                        let innerX = width * 0.5 + CGFloat(side) * width * 0.20
                        let length = width * (0.285 - CGFloat(row) * 0.065)
                        let outerX = innerX + CGFloat(side) * length
                        var feather = Path()
                        feather.move(to: CGPoint(x: innerX, y: yTop))
                        feather.addLine(to: CGPoint(x: outerX, y: yTop - height * 0.012))
                        feather.addLine(to: CGPoint(x: outerX - CGFloat(side) * width * 0.045, y: yTop + height * 0.068))
                        feather.addLine(to: CGPoint(x: innerX, y: yTop + height * 0.068))
                        feather.closeSubpath()
                        context.fill(feather, with: .color(row == 0 ? Theme.brassBright : Theme.brass.opacity(0.82)))
                    }
                }
            }

            // Rondana central.
            Circle()
                .fill(Theme.paper)
                .frame(width: size * 0.46, height: size * 0.46)
                .overlay(
                    Circle().strokeBorder(Theme.brass, lineWidth: max(1.1, size * 0.05))
                )
                .shadow(color: Color.black.opacity(0.25), radius: size * 0.03, y: size * 0.015)

            Image(systemName: "wind")
                .font(.system(size: size * 0.225, weight: .bold))
                .foregroundStyle(Color(hex: 0x6C1F18))
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.19, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.19, style: .continuous)
                .strokeBorder(Theme.brassBright.opacity(0.9), lineWidth: max(0.8, size * 0.03))
        )
        .shadow(color: Color.black.opacity(0.28), radius: size * 0.12, x: 0, y: size * 0.06)
        .accessibilityHidden(true)
    }
}

// MARK: - Etiquetas, sellos y controles

struct StatusPill: View {
    let severity: MemoryPressureLevel
    var short: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Theme.pressureColor(severity))
                .frame(width: 5.5, height: 5.5)
            Text(short ? severity.shortTitle : severity.title)
                .font(.aireLabel(9.5, weight: .bold))
                .textCase(.uppercase)
                .tracking(0.7)
                .foregroundStyle(Theme.pressureColor(severity))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Theme.pressureSoftColor(severity))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(Theme.pressureColor(severity).opacity(0.38), lineWidth: 0.8)
        )
        .fixedSize()
    }
}

/// Sello «PRO» / «PILOTO» de la Edición Piloto.
struct ProTag: View {
    var text: String = "PRO"
    var outlined: Bool = false

    var body: some View {
        Text(text)
            .font(.aireLabel(8.5, weight: .bold))
            .tracking(1.2)
            .foregroundStyle(outlined ? Theme.brass : Theme.brassInk)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(outlined ? Color.clear : Theme.brassBright)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .strokeBorder(Theme.brass.opacity(outlined ? 0.8 : 0.0), lineWidth: 0.8)
            )
            .fixedSize()
            .accessibilityLabel(text == "PRO" ? "Función Pro" : text)
    }
}

/// Sobreventana de rótulo en mayúsculas, estilo placa grabada.
struct AireOverline: View {
    let text: String
    var tint: Color = Theme.brass
    var size: CGFloat = 9.5

    var body: some View {
        Text(text)
            .font(.aireLabel(size, weight: .bold))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundStyle(tint)
            .lineLimit(1)
    }
}

/// Hélice giratoria para estados de carga.
struct DecoSpinner: View {
    var color: Color = Theme.brass
    var lineWidth: CGFloat = 1.8
    @State private var spinning = false

    var body: some View {
        Circle()
            .trim(from: 0.08, to: 0.78)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            .rotationEffect(.degrees(spinning ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) {
                    spinning = true
                }
            }
    }
}

struct IconButton: View {
    let systemImage: String
    let help: String
    var size: CGFloat = 28
    var tint: Color? = nil
    var isActive: Bool = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(tint ?? (hovering || isActive ? Theme.brass : Theme.textSecondary))
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(hovering || isActive ? Theme.hover : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Theme.brass.opacity(hovering || isActive ? 0.45 : 0), lineWidth: 0.8)
                )
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Botón principal: boleto de latón con doble filete, rótulo en Futura y progreso integrado.
struct AirePrimaryButton: View {
    @EnvironmentObject private var prefs: Preferences

    let title: String
    var systemImage: String = "sparkles"
    var isWorking: Bool = false
    var progress: Double? = nil
    var height: CGFloat = 38
    var fontSize: CGFloat = 12
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: { if !isWorking { action() } }) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(prefs.accent.gradient)

                if isWorking, let progress {
                    GeometryReader { geometry in
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.white.opacity(0.18))
                            .frame(width: max(0, geometry.size.width * min(max(progress, 0), 1)))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }

                HStack(spacing: 7) {
                    if isWorking {
                        DecoSpinner(color: prefs.accent.onAccent, lineWidth: 1.6)
                            .frame(width: 11, height: 11)
                    } else {
                        Image(systemName: systemImage)
                            .font(.system(size: fontSize - 1, weight: .bold))
                    }
                    Text(isWorking ? "\(title)…" : title)
                        .font(.aireLabel(fontSize, weight: .bold))
                        .textCase(.uppercase)
                        .tracking(0.9)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 4)
                    if isWorking, let progress {
                        Text("\(Int((min(max(progress, 0), 1) * 100).rounded())) %")
                            .font(.aireData(fontSize - 0.5, weight: .bold))
                            .opacity(0.92)
                    }
                }
                .foregroundStyle(prefs.accent.onAccent)
                .padding(.horizontal, 12)
            }
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .strokeBorder(prefs.accent.onAccent.opacity(0.34), lineWidth: 0.8)
                    .padding(3.2)
            )
            .shadow(
                color: Color.black.opacity(isWorking ? 0.12 : (hovering ? 0.30 : 0.22)),
                radius: hovering && !isWorking ? 7 : 4,
                x: 0,
                y: 2.5
            )
            .brightness(hovering && !isWorking ? 0.045 : 0)
            .scaleEffect(hovering && !isWorking ? 1.01 : 1)
            .opacity(isWorking ? 0.95 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.14), value: hovering)
        .animation(.easeInOut(duration: 0.2), value: progress)
        .help(title)
        .accessibilityLabel(isWorking ? "\(title) en curso" : title)
    }
}

/// Botón secundario: boleto troquelado, fondo pergamino y rótulo Futura.
struct AireSecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color? = nil
    var height: CGFloat = 36
    var fontSize: CGFloat = 11.5
    var horizontalPadding: CGFloat = 12
    var fill: Color = Theme.surface.opacity(0.55)
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: fontSize - 1, weight: .bold))
                }
                Text(title)
                    .font(.aireLabel(fontSize, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.7)
                    .lineLimit(1)
            }
            .foregroundStyle(tint ?? Theme.textPrimary)
            .padding(.horizontal, horizontalPadding)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(hovering ? Theme.surfaceMuted : fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(hovering ? Theme.brass.opacity(0.7) : Theme.borderStrong.opacity(0.7), lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .strokeBorder(Theme.brass.opacity(0.22), lineWidth: 0.6)
                    .padding(2.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

/// Interruptor de palanca de cabina. Si `isLocked`, muestra un candado y avisa al pulsar
/// para abrir la ventana de la Edición Piloto en lugar de cambiar el valor.
struct AireSwitch: View {
    @Binding var isOn: Bool
    var accent: AccentOption
    var isLocked: Bool = false
    var isDimmed: Bool = false
    var onLockedTap: (() -> Void)? = nil

    var body: some View {
        Button(action: {
            if isLocked {
                onLockedTap?()
            } else {
                withAnimation(.easeInOut(duration: 0.16)) { isOn.toggle() }
            }
        }) {
            ZStack(alignment: (isOn && !isLocked) ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Theme.track)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Theme.borderStrong.opacity(0.55), lineWidth: 0.9)
                    )
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(accent.gradient)
                    .opacity(isOn && !isLocked ? 1 : 0)
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(Theme.brass)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 5)
                } else {
                    Circle()
                        .fill(isOn ? Theme.paper : Theme.surfaceRaised)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(Theme.brass.opacity(0.65), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.22), radius: 1.4, x: 0, y: 1)
                        .padding(3)
                }
            }
            .frame(width: 39, height: 23)
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .buttonStyle(.plain)
        .opacity(isDimmed ? 0.45 : 1)
        .disabled(isDimmed)
        .accessibilityValue(isLocked ? (isOn ? "Activado, requiere Pro" : "Desactivado, requiere Pro") : (isOn ? "Activado" : "Desactivado"))
    }
}

/// Fila clave/descripción + control, usada en Ajustes. `badge` muestra un sello PRO/PILOTO.
struct SettingRow<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let badge: String?
    let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, badge: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2.5) {
                HStack(alignment: .center, spacing: 6) {
                    Text(title)
                        .font(.aireBody(13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    if let badge {
                        ProTag(text: badge)
                    }
                }
                if let subtitle {
                    Text(subtitle)
                        .font(.aireBody(11.3))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(1.6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(Theme.border.opacity(0.75))
            .frame(height: 0.8)
    }
}

// MARK: - Avisos internos

struct ToastMessage: Identifiable, Equatable {
    enum Kind: Equatable {
        case success
        case info
        case warning
        case error
    }

    let id = UUID()
    let kind: Kind
    let text: String

    var color: Color {
        switch kind {
        case .success: return Theme.success
        case .info: return Theme.info
        case .warning: return Theme.warning
        case .error: return Theme.danger
        }
    }

    var icon: String {
        switch kind {
        case .success: return "checkmark.circle.fill"
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        }
    }
}

struct ToastView: View {
    let toast: ToastMessage

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: toast.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(toast.color)
                .padding(.top, 1)
            Text(toast.text)
                .font(.aireBody(12, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(1.6)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: 350, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Theme.surfaceRaised)
                .shadow(color: Color.black.opacity(0.30), radius: 14, x: 0, y: 7)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.55), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(toast.color.opacity(0.35), lineWidth: 0.7)
                .padding(3)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }
}

/// Registro de diagnóstico opcional: solo escribe si AIRE_DEBUG=1 al arrancar.
func aireDebugLog(_ message: @autoclosure () -> String) {
    guard ProcessInfo.processInfo.environment["AIRE_DEBUG"] == "1" else { return }
    print("[Aire] \(message())")
    fflush(stdout)
}

struct AppInfo {
    static var version: String {
        if let override = ProcessInfo.processInfo.environment["AIRE_VERSION_OVERRIDE"], !override.isEmpty {
            return override
        }
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    static var build: String {
        if let override = ProcessInfo.processInfo.environment["AIRE_BUILD_OVERRIDE"], !override.isEmpty {
            return override
        }
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    static var versionLine: String {
        "Versión \(version) (\(build))"
    }
}
