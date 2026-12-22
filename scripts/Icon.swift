import Cocoa

// Render the hint badge at every iconset resolution.
let folder = CommandLine.arguments[1]
for size in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let pixels = size * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
      colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ratio = CGFloat(pixels) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: ratio, y: ratio)
    let base = NSBezierPath(
      roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 192, yRadius: 192)
    NSGradient(
      starting: NSColor(srgbRed: 0.18, green: 0.21, blue: 0.27, alpha: 1),
      ending: NSColor(srgbRed: 0.045, green: 0.055, blue: 0.09, alpha: 1))!.draw(
        in: base, angle: -90)
    let badge = NSBezierPath(
      roundedRect: NSRect(x: 232, y: 249, width: 560, height: 468), xRadius: 94, yRadius: 94)
    let point = NSBezierPath()
    point.move(to: NSPoint(x: 418, y: 710))
    point.line(to: NSPoint(x: 512, y: 804))
    point.line(to: NSPoint(x: 606, y: 710))
    NSColor(srgbRed: 1, green: 0.91, blue: 0.47, alpha: 1).setFill()
    point.fill()
    badge.fill()
    let style: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: 428, weight: .heavy),
      .foregroundColor: NSColor(srgbRed: 0.09, green: 0.1, blue: 0.14, alpha: 1),
    ]
    let letter = "h" as NSString
    letter.draw(
      at: NSPoint(x: 512 - letter.size(withAttributes: style).width / 2, y: 228),
      withAttributes: style)
    NSGraphicsContext.current = nil
    let suffix = scale == 2 ? "@2x" : ""
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "\(folder)/icon_\(size)x\(size)\(suffix).png"))
  }
}
