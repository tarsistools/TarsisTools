import AppKit
import CoreGraphics
import Foundation

// Genera el icono maestro de Aire de TarsisTools (1024×1024 PNG), edición de aviación de los años 20:
// cartel nocturno, rayos de sol, alas Art Déco de latón y rondana con el viento.
// Uso: make_icon <ruta-de-salida.png>

guard CommandLine.arguments.count >= 2 else {
    fputs("Uso: make_icon <salida.png>\n", stderr)
    exit(2)
}
let outputPath = CommandLine.arguments[1]
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("No se pudo crear el contexto gráfico\n", stderr)
    exit(1)
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255
    let g = CGFloat((hex >> 8) & 0xFF) / 255
    let b = CGFloat(hex & 0xFF) / 255
    return CGColor(colorSpace: colorSpace, components: [r, g, b, alpha])!
}

func nsColor(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

let brass = color(0xC6964A)
let brassBright = color(0xEACD8E)
let brassDeep = color(0x8B6024)
let cream = color(0xF6ECD4)
let oxblood = color(0x6A1D17)
let ink = color(0x0C1A24)

ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

let iconRect = CGRect(x: 64, y: 64, width: 896, height: 896)
let outerRadius: CGFloat = 196
let backgroundPath = CGPath(roundedRect: iconRect, cornerWidth: outerRadius, cornerHeight: outerRadius, transform: nil)

// MARK: Fondo: noche profunda con horizonte granate
ctx.saveGState()
ctx.addPath(backgroundPath)
ctx.clip()

let bgColors = [color(0x17364A), color(0x0E2231), color(0x3A1210)] as CFArray
if let bg = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(
        bg,
        start: CGPoint(x: 180, y: 980),
        end: CGPoint(x: 880, y: 70),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}

// Rayos de sol Art Déco desde el centro de la rondana.
let sunCenter = CGPoint(x: 512, y: 572)
ctx.saveGState()
ctx.translateBy(x: sunCenter.x, y: sunCenter.y)
let rayCount = 36
for index in 0..<rayCount {
    let baseAngle = Double(index) * (2 * Double.pi / Double(rayCount))
    let halfWidth = Double.pi / Double(rayCount) * (index % 2 == 0 ? 0.92 : 0.46)
    let radius: CGFloat = 1400
    let path = CGMutablePath()
    path.move(to: .zero)
    path.addLine(to: CGPoint(x: cos(baseAngle - halfWidth) * Double(radius), y: sin(baseAngle - halfWidth) * Double(radius)))
    path.addLine(to: CGPoint(x: cos(baseAngle + halfWidth) * Double(radius), y: sin(baseAngle + halfWidth) * Double(radius)))
    path.closeSubpath()
    ctx.addPath(path)
    ctx.setFillColor(index % 2 == 0 ? color(0xEACD8E, 0.085) : color(0x0A131B, 0.16))
    ctx.fillPath()
}
ctx.restoreGState()

// Halos concéntricos tras las alas.
for (index, radius) in [CGFloat(286), 356, 438].enumerated() {
    let rect = CGRect(x: sunCenter.x - radius, y: sunCenter.y - radius, width: radius * 2, height: radius * 2)
    ctx.setStrokeColor(color(0xEACD8E, index == 0 ? 0.34 : 0.17))
    ctx.setLineWidth(index == 0 ? 5 : 2.5)
    ctx.strokeEllipse(in: rect)
}

// Viñeta inferior para dar profundidad al texto.
let shadeColors = [color(0x050D14, 0.0), color(0x050D14, 0.62)] as CFArray
if let shade = CGGradient(colorsSpace: colorSpace, colors: shadeColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        shade,
        start: CGPoint(x: 512, y: 420),
        end: CGPoint(x: 512, y: 70),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}
ctx.restoreGState()

// MARK: Alas Art Déco de latón (tres plumas escalonadas por lado)
let wingRows: [(top: CGFloat, height: CGFloat, length: CGFloat, fill: CGColor, light: CGColor)] = [
    (634, 66, 330, brassBright, color(0xFFF1CE, 0.85)),
    (558, 60, 272, brass, color(0xEACD8E, 0.65)),
    (488, 54, 212, color(0xB07E36), color(0xC6964A, 0.55))
]
for side in [-1.0, 1.0] {
    let dir = CGFloat(side)
    let rootX = 512 + dir * 120
    for row in wingRows {
        let outerX = rootX + dir * row.length
        let tipSweep: CGFloat = 30
        let feather = CGMutablePath()
        feather.move(to: CGPoint(x: rootX, y: row.top))
        feather.addLine(to: CGPoint(x: outerX, y: row.top))
        feather.addLine(to: CGPoint(x: outerX + dir * 10, y: row.top - row.height * 0.24))
        feather.addLine(to: CGPoint(x: outerX - dir * tipSweep, y: row.top - row.height))
        feather.addLine(to: CGPoint(x: rootX, y: row.top - row.height))
        feather.closeSubpath()
        ctx.addPath(feather)
        ctx.setFillColor(row.fill)
        ctx.fillPath()

        // Filete de luz superior.
        var highlight = CGMutablePath()
        highlight.move(to: CGPoint(x: rootX, y: row.top - 4))
        highlight.addLine(to: CGPoint(x: outerX - dir * 8, y: row.top - 4))
        ctx.addPath(highlight)
        ctx.setStrokeColor(row.light)
        ctx.setLineWidth(4)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }
}

// MARK: Rondana central
ctx.setFillColor(color(0x08121A, 0.35))
ctx.fillEllipse(in: CGRect(x: 512 - 224, y: 572 - 230, width: 448, height: 448))

let roundelOuter = CGRect(x: 512 - 214, y: 572 - 214, width: 428, height: 428)
ctx.setFillColor(brass)
ctx.fillEllipse(in: roundelOuter)
ctx.setStrokeColor(brassBright)
ctx.setLineWidth(6)
ctx.strokeEllipse(in: roundelOuter.insetBy(dx: 3, dy: 3))

let roundelInner = roundelOuter.insetBy(dx: 24, dy: 24)
ctx.saveGState()
ctx.addEllipse(in: roundelInner)
ctx.clip()
let faceColors = [color(0xFBF4E4), color(0xEBDDBC)] as CFArray
if let face = CGGradient(colorsSpace: colorSpace, colors: faceColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        face,
        start: CGPoint(x: 512, y: 780),
        end: CGPoint(x: 512, y: 360),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}
ctx.restoreGState()

// Aro granate interior y 24 marcas de graduación.
let innerRing = roundelInner.insetBy(dx: 16, dy: 16)
ctx.setStrokeColor(color(0x7C261E, 0.9))
ctx.setLineWidth(8)
ctx.strokeEllipse(in: innerRing)
for index in 0..<24 {
    let theta = Double(index) * (2 * Double.pi / 24)
    let r0 = innerRing.width / 2 - (index % 6 == 0 ? 22 : 14)
    let r1 = innerRing.width / 2 - 4
    let c = CGPoint(x: 512, y: 572)
    var tick = CGMutablePath()
    tick.move(to: CGPoint(x: c.x + CGFloat(cos(theta)) * r0, y: c.y + CGFloat(sin(theta)) * r0))
    tick.addLine(to: CGPoint(x: c.x + CGFloat(cos(theta)) * r1, y: c.y + CGFloat(sin(theta)) * r1))
    ctx.addPath(tick)
    ctx.setStrokeColor(index % 6 == 0 ? color(0x8B6024, 0.9) : color(0x8B6024, 0.45))
    ctx.setLineWidth(index % 6 == 0 ? 5 : 2.5)
    ctx.setLineCap(.round)
    ctx.strokePath()
}

// Símbolo del viento en el centro de la rondana.
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
let palette = NSImage.SymbolConfiguration(paletteColors: [nsColor(0x6A1D17)])
let symbolConfig = NSImage.SymbolConfiguration(pointSize: 172, weight: .bold).applying(palette)
if let symbol = NSImage(systemSymbolName: "wind", accessibilityDescription: nil)?.withSymbolConfiguration(symbolConfig) {
    let targetWidth: CGFloat = 196
    let scale = targetWidth / max(symbol.size.width, 1)
    let drawSize = CGSize(width: targetWidth, height: symbol.size.height * scale)
    let drawRect = CGRect(x: 512 - drawSize.width / 2, y: 572 - drawSize.height / 2 - 2, width: drawSize.width, height: drawSize.height)
    symbol.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: false, hints: nil)
}
NSGraphicsContext.restoreGraphicsState()

// MARK: Ornamento y firma TARSISTOOLS
func drawDiamond(center: CGPoint, radius: CGFloat, fill: CGColor) {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: center.x, y: center.y + radius))
    path.addLine(to: CGPoint(x: center.x + radius, y: center.y))
    path.addLine(to: CGPoint(x: center.x, y: center.y - radius))
    path.addLine(to: CGPoint(x: center.x - radius, y: center.y))
    path.closeSubpath()
    ctx.addPath(path)
    ctx.setFillColor(fill)
    ctx.fillPath()
}

let textBaselineY: CGFloat = 150
let ornamentY: CGFloat = 252
// Filetes con rombo central.
for (startX, endX) in [(CGFloat(235), CGFloat(455)), (CGFloat(569), CGFloat(789))] {
    var line = CGMutablePath()
    line.move(to: CGPoint(x: startX, y: ornamentY))
    line.addLine(to: CGPoint(x: endX, y: ornamentY))
    ctx.addPath(line)
    ctx.setStrokeColor(brassBright)
    ctx.setLineWidth(3.5)
    ctx.setLineCap(.round)
    ctx.strokePath()
}
drawDiamond(center: CGPoint(x: 512, y: ornamentY), radius: 13, fill: brassBright)
drawDiamond(center: CGPoint(x: 512 - 26, y: ornamentY), radius: 6, fill: brass)
drawDiamond(center: CGPoint(x: 512 + 26, y: ornamentY), radius: 6, fill: brass)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
let font = NSFont(name: "Futura-Bold", size: 43) ?? NSFont.boldSystemFont(ofSize: 43)
let attributes: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: nsColor(0xF6ECD4),
    .kern: 11.5
]
let title = NSAttributedString(string: "TARSISTOOLS", attributes: attributes)
let titleSize = title.size()
title.draw(at: NSPoint(x: 512 - titleSize.width / 2 + 5.75, y: textBaselineY))
NSGraphicsContext.restoreGraphicsState()

// Estrellas de latón sobre las alas (tres pequeños rombos).
for (dx, r) in [(CGFloat(0), CGFloat(15)), (CGFloat(36), CGFloat(8)), (CGFloat(-36), CGFloat(8))] {
    drawDiamond(center: CGPoint(x: 512 + dx, y: 878), radius: r, fill: dx == 0 ? brassBright : brass)
}

// MARK: Marco doble de latón
ctx.addPath(backgroundPath)
ctx.setStrokeColor(brassBright)
ctx.setLineWidth(12)
ctx.strokePath()

let innerFrame = CGPath(
    roundedRect: iconRect.insetBy(dx: 20, dy: 20),
    cornerWidth: outerRadius - 20,
    cornerHeight: outerRadius - 20,
    transform: nil
)
ctx.addPath(innerFrame)
ctx.setStrokeColor(color(0xEACD8E, 0.55))
ctx.setLineWidth(3)
ctx.strokePath()

// MARK: Guardar PNG
guard let image = ctx.makeImage() else {
    fputs("No se pudo crear la imagen\n", stderr)
    exit(1)
}
let bitmap = NSBitmapImageRep(cgImage: image)
guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("No se pudo codificar el PNG\n", stderr)
    exit(1)
}
do {
    try png.write(to: URL(fileURLWithPath: outputPath))
} catch {
    fputs("No se pudo escribir \(outputPath): \(error)\n", stderr)
    exit(1)
}
print("Icono maestro generado en \(outputPath)")
