// Draws the 1024×1024 app icon: three stacked cards and a lock.
//   swift scripts/make_icon.swift App/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import AppKit

let size = 1024.0
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rgb(_ r: Double, _ g: Double, _ b: Double) -> NSColor { NSColor(deviceRed: r, green: g, blue: b, alpha: 1) }

// background (opaque, no alpha: required for iOS icons)
NSGradient(starting: rgb(0.06, 0.09, 0.20), ending: rgb(0.10, 0.28, 0.45))!
    .draw(in: NSRect(x: 0, y: 0, width: size, height: size), angle: -90)

// three cards, Wallet-style: each shows a strip, the front one in full
let cardW = 720.0, cardH = cardW / 1.586
let x = (size - cardW) / 2
let colors: [(NSColor, NSColor)] = [
    (rgb(1.00, 0.62, 0.18), rgb(0.93, 0.40, 0.10)),
    (rgb(0.30, 0.82, 0.55), rgb(0.10, 0.60, 0.40)),
    (rgb(0.35, 0.62, 1.00), rgb(0.20, 0.38, 0.92)),
]
for (i, (top, bottom)) in colors.enumerated() {
    let y = 640.0 - Double(i) * 130 - cardH + 150
    let rect = NSRect(x: x, y: y, width: cardW, height: cardH)
    let path = NSBezierPath(roundedRect: rect, xRadius: 44, yRadius: 44)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 30
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    top.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: top, ending: bottom)!.draw(in: path, angle: -60)
    // a stripe and a chip-like detail on each card
    NSColor.white.withAlphaComponent(0.35).setFill()
    NSBezierPath(roundedRect: NSRect(x: x + 50, y: y + cardH - 80, width: 200, height: 26), xRadius: 13, yRadius: 13).fill()
}

// lock badge on the front card
let badge = NSRect(x: size / 2 - 120, y: 170, width: 240, height: 240)
NSColor.white.setFill()
NSBezierPath(ovalIn: badge).fill()
let lockColor = rgb(0.10, 0.22, 0.45)
lockColor.setFill()
NSBezierPath(roundedRect: NSRect(x: badge.midX - 62, y: badge.minY + 55, width: 124, height: 92), xRadius: 14, yRadius: 14).fill()
let shackle = NSBezierPath()
shackle.lineWidth = 22
shackle.move(to: NSPoint(x: badge.midX - 40, y: badge.minY + 140))
shackle.line(to: NSPoint(x: badge.midX - 40, y: badge.minY + 165))
shackle.appendArc(withCenter: NSPoint(x: badge.midX, y: badge.minY + 165), radius: 40, startAngle: 180, endAngle: 0, clockwise: true)
shackle.line(to: NSPoint(x: badge.midX + 40, y: badge.minY + 140))
lockColor.setStroke()
shackle.stroke()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
