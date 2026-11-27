// Renders the app icon into an .iconset directory: swift scripts/make-icon.swift <out.iconset>
// Then: iconutil -c icns <out.iconset> -o Resources/AppIcon.icns
import AppKit

let outDir = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

func color(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

/// Draws on a 1024-point canvas following the macOS icon grid (824pt body, 100pt margin).
func drawIcon() {
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.shadowBlurRadius = 24
    shadow.set()
    color(0xFFFFFF).setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    NSGradient(starting: color(0xFFFFFF), ending: color(0xEEF1F5))!.draw(in: body, angle: -90)

    let headerHeight: CGFloat = 230
    let header = NSRect(x: body.minX, y: body.maxY - headerHeight, width: body.width, height: headerHeight)
    NSGradient(starting: color(0x4C8DF6), ending: color(0x1F5FD6))!.draw(in: header, angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Binder rings across the header.
    for x in [body.minX + 230, body.maxX - 230] {
        let ring = NSRect(x: x - 28, y: header.midY - 10, width: 56, height: 120)
        color(0xFFFFFF).withAlphaComponent(0.92).setFill()
        NSBezierPath(roundedRect: ring, xRadius: 28, yRadius: 28).fill()
    }

    // 7 x 5 day grid with one highlighted "today".
    let columns = 7, rows = 5
    let inset: CGFloat = 80, gap: CGFloat = 22
    let gridRect = NSRect(
        x: body.minX + inset, y: body.minY + inset,
        width: body.width - inset * 2, height: header.minY - body.minY - inset * 1.6
    )
    let cell = min(
        (gridRect.width - gap * CGFloat(columns - 1)) / CGFloat(columns),
        (gridRect.height - gap * CGFloat(rows - 1)) / CGFloat(rows)
    )
    let gridWidth = cell * CGFloat(columns) + gap * CGFloat(columns - 1)
    let gridHeight = cell * CGFloat(rows) + gap * CGFloat(rows - 1)
    let origin = NSPoint(x: gridRect.midX - gridWidth / 2, y: gridRect.midY - gridHeight / 2)
    let today = (column: 4, row: 2)

    for row in 0..<rows {
        for column in 0..<columns {
            let rect = NSRect(
                x: origin.x + CGFloat(column) * (cell + gap),
                y: origin.y + CGFloat(rows - 1 - row) * (cell + gap),
                width: cell, height: cell
            )
            if (column, row) == today {
                color(0x2F74EC).setFill()
                NSBezierPath(ovalIn: rect.insetBy(dx: -10, dy: -10)).fill()
            } else {
                color(0xD3D9E2).setFill()
                NSBezierPath(roundedRect: rect.insetBy(dx: 8, dy: 8), xRadius: 14, yRadius: 14).fill()
            }
        }
    }
}

func render(pixels: Int) throws -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = NSSize(width: 1024, height: 1024)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    drawIcon()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let file = outDir.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        try render(pixels: points * scale).write(to: file)
    }
}
print("Wrote \(outDir.path)")
