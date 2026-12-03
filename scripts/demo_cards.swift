// Draws fictional card images for the demo video (all names and numbers are made up).
//   swift scripts/demo_cards.swift <output dir>
// Writes <slug>-front.png / <slug>-back.png at ID-1 proportions.
import AppKit

let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "demo-cards")
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let W = 1012.0, H = 638.0

func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> NSColor { NSColor(deviceRed: r, green: g, blue: b, alpha: a) }

func font(_ size: Double, _ weight: NSFont.Weight = .regular, mono: Bool = false) -> NSFont {
    mono ? NSFont.monospacedSystemFont(ofSize: size, weight: weight) : NSFont.systemFont(ofSize: size, weight: weight)
}

func text(_ s: String, _ x: Double, _ y: Double, _ f: NSFont, _ c: NSColor = .white, kern: Double = 0) {
    // y measured from the top
    let attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: c, .kern: kern]
    let str = NSAttributedString(string: s, attributes: attrs)
    str.draw(at: NSPoint(x: x, y: H - y - str.size().height))
}

func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> NSRect { NSRect(x: x, y: H - y - h, width: w, height: h) }

func fill(_ r: NSRect, _ c: NSColor, radius: Double = 0) {
    c.setFill()
    NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill()
}

func gradient(_ a: NSColor, _ b: NSColor, angle: Double = -35) {
    NSGradient(starting: a, ending: b)!.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: angle)
}

func chip(_ x: Double, _ y: Double) {
    let r = rect(x, y, 110, 82)
    NSGradient(starting: rgb(0.95, 0.85, 0.55), ending: rgb(0.75, 0.6, 0.3))!.draw(in: NSBezierPath(roundedRect: r, xRadius: 12, yRadius: 12), angle: -45)
    rgb(0.55, 0.42, 0.2, 0.6).setStroke()
    for dy in [27.0, 55.0] {
        let p = NSBezierPath(); p.lineWidth = 2
        p.move(to: NSPoint(x: r.minX, y: r.minY + dy)); p.line(to: NSPoint(x: r.maxX, y: r.minY + dy)); p.stroke()
    }
    let p = NSBezierPath(); p.lineWidth = 2
    p.move(to: NSPoint(x: r.midX, y: r.minY)); p.line(to: NSPoint(x: r.midX, y: r.maxY)); p.stroke()
}

func barcode(_ x: Double, _ y: Double, _ w: Double, _ h: Double, seed: Int) {
    fill(rect(x - 20, y - 16, w + 40, h + 60), .white, radius: 8)
    var rng = seed
    var cx = x
    NSColor.black.setFill()
    while cx < x + w {
        rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff
        let bar = Double(2 + rng % 5), gap = Double(2 + (rng >> 8) % 4)
        NSRect(x: cx, y: H - y - h, width: min(bar, x + w - cx), height: h).fill()
        cx += bar + gap
    }
}

func render(_ name: String, _ draw: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appending(path: "\(name).png"))
}

func backStripe(_ fine: String, phone: String) {
    fill(rect(0, 60, W, 110), rgb(0.08, 0.08, 0.08))
    fill(rect(50, 220, 600, 80), rgb(0.96, 0.95, 0.9))
    for i in 0..<12 { fill(rect(50, 230 + Double(i) * 6, 600, 2), rgb(0.85, 0.82, 0.75)) }
    fill(rect(670, 220, 130, 80), .white)
    text("123", 700, 240, font(36, .semibold, mono: true), .black)
    text(fine, 50, 350, font(22), rgb(1, 1, 1, 0.85))
    text(phone, 50, 540, font(26, .semibold), .white)
}

// Northwind Bank credit card
render("northwind-front") {
    gradient(rgb(0.07, 0.12, 0.30), rgb(0.18, 0.40, 0.62))
    text("NORTHWIND BANK", 60, 50, font(44, .heavy), .white, kern: 4)
    text("Platinum Rewards", 62, 108, font(26, .medium), rgb(0.8, 0.88, 1))
    chip(70, 210)
    text("4000  1234  5678  9010", 60, 360, font(58, .medium, mono: true), .white)
    text("VALID THRU  12/29", 60, 450, font(24, .medium, mono: true), rgb(0.85, 0.9, 1))
    text("ALEX SAMPLE", 60, 520, font(36, .semibold, mono: true), .white)
    // contactless waves
    rgb(1, 1, 1, 0.85).setStroke()
    for i in 0..<4 {
        let arc = NSBezierPath(); arc.lineWidth = 7; arc.lineCapStyle = .round
        arc.appendArc(withCenter: NSPoint(x: 820, y: H - 245), radius: 18 + Double(i) * 18, startAngle: -40, endAngle: 40)
        arc.stroke()
    }
}
render("northwind-back") {
    gradient(rgb(0.10, 0.16, 0.34), rgb(0.16, 0.32, 0.52))
    backStripe("This card is property of Northwind Bank (a fictional bank).\nAuthorized signature required. Not valid unless signed.", phone: "Lost or stolen?  1-800-555-0101")
}

// Contoso Health insurance card
render("contoso-front") {
    fill(NSRect(x: 0, y: 0, width: W, height: H), .white)
    fill(rect(0, 0, W, 130), rgb(0.0, 0.47, 0.75))
    text("Contoso Health", 50, 30, font(54, .bold), .white)
    text("PPO", 860, 42, font(44, .heavy), rgb(0.75, 0.92, 1))
    let dark = rgb(0.12, 0.15, 0.2), grey = rgb(0.4, 0.45, 0.5)
    text("Member", 50, 165, font(24, .medium), grey); text("ALEX SAMPLE", 50, 195, font(38, .bold), dark)
    text("Member ID", 50, 265, font(24, .medium), grey); text("CHX 4471 2290 01", 50, 295, font(36, .semibold, mono: true), dark)
    text("Group", 620, 265, font(24, .medium), grey); text("88123", 620, 295, font(36, .semibold, mono: true), dark)
    fill(rect(50, 380, 912, 2), rgb(0.85, 0.88, 0.9))
    for (i, (label, value)) in [("Primary care", "$20"), ("Specialist", "$40"), ("Urgent care", "$50"), ("ER", "$250")].enumerated() {
        let x = 50 + Double(i) * 230
        text(label, x, 405, font(22, .medium), grey); text(value, x, 440, font(40, .bold), rgb(0.0, 0.42, 0.68))
    }
    text("RxBIN 610014   RxPCN CONTOSO   RxGrp CHRX1", 50, 560, font(24, .medium, mono: true), grey)
}
render("contoso-back") {
    fill(NSRect(x: 0, y: 0, width: W, height: H), rgb(0.95, 0.97, 0.99))
    fill(rect(0, 0, W, 16), rgb(0.0, 0.47, 0.75))
    let dark = rgb(0.12, 0.15, 0.2)
    text("Member Services", 50, 60, font(36, .bold), dark)
    let lines = ["Customer service        1-800-555-0142", "24/7 Nurse line         1-800-555-0177",
                 "Pharmacy help           1-800-555-0190", "Providers: file claims to Contoso Health,",
                 "PO Box 0000, Springfield (fictional insurer)."]
    for (i, l) in lines.enumerated() { text(l, 50, 140 + Double(i) * 56, font(28, .regular, mono: true), dark) }
    text("contoso-health.example", 50, 560, font(28, .semibold), rgb(0.0, 0.42, 0.68))
}

// FreshMart Rewards loyalty card
render("freshmart-front") {
    gradient(rgb(0.13, 0.62, 0.32), rgb(0.05, 0.42, 0.22))
    fill(rect(60, 70, 120, 120), rgb(1, 1, 1, 0.95), radius: 60)
    text("F", 95, 82, font(90, .black), rgb(0.1, 0.55, 0.28))
    text("FreshMart", 210, 70, font(80, .heavy), .white)
    text("REWARDS", 214, 165, font(34, .bold), rgb(0.85, 1, 0.85), kern: 10)
    text("Member since 2021", 60, 470, font(28, .medium), rgb(0.9, 1, 0.9))
    text("Scan at checkout to earn points", 60, 520, font(28, .regular), rgb(0.9, 1, 0.9))
}
render("freshmart-back") {
    fill(NSRect(x: 0, y: 0, width: W, height: H), rgb(0.96, 0.98, 0.96))
    text("FreshMart Rewards", 60, 50, font(40, .bold), rgb(0.1, 0.5, 0.25))
    barcode(150, 170, 712, 210, seed: 42)
    text("4 0 1 2 8 8 3 9 1 0 2 7", 290, 395, font(36, .medium, mono: true), .black)
    text("Lost card? Use your phone number at checkout.", 60, 540, font(26), rgb(0.3, 0.35, 0.3))
}

// Bayside Fitness membership (imported from Photos in the video)
render("bayside-front") {
    gradient(rgb(0.95, 0.35, 0.25), rgb(0.62, 0.12, 0.38), angle: -20)
    text("BAYSIDE", 60, 60, font(86, .black), .white, kern: 6)
    text("FITNESS CLUB", 64, 160, font(40, .bold), rgb(1, 0.88, 0.85), kern: 8)
    text("ALL ACCESS MEMBER", 60, 420, font(30, .semibold), rgb(1, 0.9, 0.9), kern: 3)
    text("ALEX SAMPLE", 60, 470, font(44, .bold, mono: true), .white)
    text("#BF-20871", 60, 535, font(32, .medium, mono: true), rgb(1, 0.9, 0.9))
}
render("bayside-back") {
    fill(NSRect(x: 0, y: 0, width: W, height: H), .white)
    fill(rect(0, 0, W, 90), rgb(0.85, 0.27, 0.3))
    text("Scan at the front desk", 60, 22, font(36, .bold), .white)
    barcode(150, 170, 712, 210, seed: 7)
    text("BF 2 0 8 7 1 0 0 4", 330, 395, font(36, .medium, mono: true), .black)
    text("Open 5am–11pm · baysidefitness.example", 60, 540, font(26), rgb(0.35, 0.35, 0.4))
}

print("wrote cards to \(outDir.path)")
