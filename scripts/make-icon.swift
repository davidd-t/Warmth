// Renders Resources/AppIcon.icns: a sun setting on a warm amber-to-ember tile.
// Run: swift scripts/make-icon.swift   (from the repo root; needs iconutil)
import AppKit
import Foundation

func drawIcon(size: CGFloat) -> NSImage {
    NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
        let s = size / 1024
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }

        // Squircle tile on the macOS icon grid (824 pt body, centred).
        let tile = CGRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
        let tilePath = CGPath(roundedRect: tile, cornerWidth: 185 * s, cornerHeight: 185 * s, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10 * s), blur: 28 * s,
                      color: NSColor.black.withAlphaComponent(0.35).cgColor)
        ctx.addPath(tilePath)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(tilePath)
        ctx.clip()
        let bg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                            colors: [NSColor(srgbRed: 1.00, green: 0.72, blue: 0.30, alpha: 1).cgColor,
                                     NSColor(srgbRed: 0.86, green: 0.30, blue: 0.10, alpha: 1).cgColor] as CFArray,
                            locations: [0, 1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])

        let config = NSImage.SymbolConfiguration(pointSize: 470 * s, weight: .medium)
            .applying(.init(paletteColors: [.white]))
        if let sun = NSImage(systemSymbolName: "sun.horizon.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(config) {
            let w = sun.size.width, h = sun.size.height
            ctx.setShadow(offset: CGSize(width: 0, height: -6 * s), blur: 24 * s,
                          color: NSColor(srgbRed: 0.5, green: 0.12, blue: 0.0, alpha: 0.45).cgColor)
            sun.draw(in: NSRect(x: (size - w) / 2, y: (size - h) / 2, width: w, height: h))
        }
        ctx.restoreGState()
        return true
    }
}

func writePNG(_ image: NSImage, pixels: Int, to url: URL) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try writePNG(drawIcon(size: CGFloat(px)), pixels: px, to: iconset.appendingPathComponent(name))
    }
}
try writePNG(drawIcon(size: 1024), pixels: 1024, to: root.appendingPathComponent("build/AppIcon-preview.png"))

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try p.run(); p.waitUntilExit()
print(p.terminationStatus == 0 ? "wrote Resources/AppIcon.icns" : "iconutil failed")
