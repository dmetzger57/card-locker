// Renders caption images for the demo video.
//   swift scripts/captions.swift <captions.tsv> <output dir>
// Each line of the TSV is "<index>\t<text>"; writes caption-<index>.png (1080×300, transparent).
import AppKit

let args = CommandLine.arguments
let lines = try! String(contentsOfFile: args[1], encoding: .utf8).split(separator: "\n")
let outDir = URL(fileURLWithPath: args[2])
let W = 1080, H = 300

for line in lines {
    let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
    guard parts.count == 2 else { continue }
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineBreakMode = .byWordWrapping
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 50, weight: .semibold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: style,
    ]
    let text = NSAttributedString(string: parts[1], attributes: attrs)
    let box = NSRect(x: 70, y: 0, width: Double(W) - 140, height: Double(H))
    let size = text.boundingRect(with: box.size, options: [.usesLineFragmentOrigin]).size
    text.draw(with: NSRect(x: box.minX, y: (Double(H) - size.height) / 2, width: box.width, height: size.height),
              options: [.usesLineFragmentOrigin])
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: outDir.appending(path: "caption-\(parts[0]).png"))
}
