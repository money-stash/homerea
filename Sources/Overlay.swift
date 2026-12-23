import Carbon
import Cocoa

class Panel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func keyDown(with event: NSEvent) { controller.type(event) }
  override func resignKey() {
    super.resignKey()
    if isVisible { controller.stop() }
  }
}
enum HintStyle: Int { case yellow, dark, glass }

class Overlay: NSView {
  private let darkFill = NSGradient(
    starting: NSColor(white: 0.23, alpha: 1), ending: NSColor(white: 0.07, alpha: 1))!
  private var glassLayer: NSView?
  func clearGlass() {
    glassLayer?.removeFromSuperview()
    glassLayer = nil
  }
  func refresh() {
    clearGlass()
    needsDisplay = true
    guard controller.hintStyle == .glass, !controller.scrolling else { return }
    let host = NSView(frame: bounds)
    #if compiler(>=6.2)
      if #available(macOS 26, *) {
        let group = NSGlassEffectContainerView(frame: bounds)
        group.contentView = host
        glassLayer = group
      }
    #endif
    if glassLayer == nil { glassLayer = host }
    if let layer = glassLayer { addSubview(layer) }
    layoutHints(glassHost: host)
  }
  private func glassBadge(_ frame: CGRect, _ title: String, _ size: CGFloat) -> NSView {
    let label = NSTextField(labelWithString: title)
    label.font = NSFont.systemFont(ofSize: size, weight: .bold)
    label.textColor = .labelColor
    label.alignment = .center
    label.sizeToFit()
    let content = NSView(frame: CGRect(origin: .zero, size: frame.size))
    label.frame = CGRect(
      x: 0, y: (frame.height - label.frame.height) / 2, width: frame.width,
      height: label.frame.height)
    content.addSubview(label)
    #if compiler(>=6.2)
      if #available(macOS 26, *) {
        let glass = NSGlassEffectView(frame: frame)
        glass.cornerRadius = 5
        glass.contentView = content
        return glass
      }
    #endif
    let material = NSVisualEffectView(frame: frame)
    material.material = .hudWindow
    material.blendingMode = .behindWindow
    material.state = .active
    material.wantsLayer = true
    material.layer?.cornerRadius = 5
    material.layer?.masksToBounds = true
    material.addSubview(content)
    return material
  }
  let fill = NSGradient(
    starting: NSColor(srgbRed: 1, green: 0.96, blue: 0.64, alpha: 1),
    ending: NSColor(srgbRed: 1, green: 0.93, blue: 0.51, alpha: 1))!

  override func draw(_ dirtyRect: NSRect) {
    let c = controller
    if c.scrolling {
      let steps = c.reversed ? "J ↑    K ↓" : "K ↑    J ↓"
      let text =
        (steps
        + tr(
          "      gg ↑ Початок      ⇧G ↓ Кінець      Esc • Вихід",
          "      gg ↑ Top      ⇧G ↓ Bottom      Esc • Exit")) as NSString
      let box = CGRect(x: bounds.midX - 196, y: 24, width: 392, height: 30)
      NSColor.black.withAlphaComponent(0.85).setFill()
      NSBezierPath(roundedRect: box, xRadius: 9, yRadius: 9).fill()
      let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: NSColor.white,
      ]
      text.draw(
        at: CGPoint(x: box.midX - text.size(withAttributes: attrs).width / 2, y: box.minY + 7),
        withAttributes: attrs)
      return
    }
    layoutHints(glassHost: nil)
  }
  private func layoutHints(glassHost: NSView?) {
    let c = controller
    let theme = c.hintStyle
    let gradient = theme == .yellow ? fill : darkFill
    let fontSize = c.labelSize
    let height = fontSize + (theme == .glass ? 6 : 4)
    let style: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: fontSize, weight: .bold),
      .foregroundColor: theme == .yellow ? NSColor.black : NSColor.white,
    ]
    if glassHost == nil { NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10).addClip() }
    var occupied = [CGRect]()
    let targets = c.items.map {
      CGRect(x: $0.minX - c.area.minX, y: c.area.maxY - $0.maxY, width: $0.width, height: $0.height)
    }
    let centers = targets.map { CGRect(x: $0.midX - 6, y: $0.midY - 5, width: 12, height: 10) }
    for (i, target) in targets.enumerated() where c.codes[i].hasPrefix(c.prefix) {
      let s = String(c.codes[i].dropFirst(c.prefix.count)) as NSString
      let size = s.size(withAttributes: style)
      let width = ceil(size.width) + 10
      func box(_ x: CGFloat, _ y: CGFloat) -> CGRect {
        CGRect(
          x: min(max(1, (x - width / 2).rounded()), bounds.width - width - 1),
          y: min(max(1, (y - height / 2).rounded()), bounds.height - height - 1), width: width,
          height: height)
      }
      var r = box(target.midX, target.midY)
      var direction = 0
      if c.grid {
        if glassHost == nil {
          NSColor.white.withAlphaComponent(0.55).setStroke()
          NSBezierPath(rect: target).stroke()
        }
      } else {
        // Prefer a pointer below the control. Keep the actual click at its center.
        let x = target.midX
        let y = target.midY
        let offset = min(21, max(14, target.height / 2 + 9)) + (height - 14) / 2
        let choices = [
          (box(x, y - offset), 1), (box(x, y + offset), -1),
          (box(target.maxX + width / 2 + 3, y), 2), (box(target.minX - width / 2 - 3, y), -2),
        ]
        var best = Int.max
        for (b, d) in choices {
          var cost = occupied.contains(where: { $0.intersects(b) }) ? 100 : 0
          if !bounds.insetBy(dx: 3, dy: 3).contains(b) { cost += 35 }
          if centers[i].intersects(b) { cost += 50 }
          if centers.contains(where: { $0.intersects(b) }) { cost += 20 }
          if cost < best {
            best = cost
            r = b
            direction = d
          }
          if cost == 0 { break }
        }
        occupied.append(r.insetBy(dx: -1, dy: -1))
      }
      if let host = glassHost {
        host.addSubview(glassBadge(r, s as String, fontSize))
        continue
      }
      let border =
        theme == .yellow ? NSColor(white: 0.31, alpha: 1) : NSColor.white.withAlphaComponent(0.72)
      if theme != .glass {
        let path = NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3)
        border.setStroke()
        path.lineWidth = 1
        path.stroke()
        gradient.draw(in: path, angle: -90)
      }
      if direction != 0 {
        let vertical = abs(direction) == 1
        let sign: CGFloat = direction > 0 ? 1 : -1
        let p = NSPoint(
          x: vertical ? r.midX : r.midX - sign * r.width / 2,
          y: vertical ? r.midY + sign * height / 2 : r.midY)
        let arrow = NSBezierPath()
        arrow.move(to: NSPoint(x: p.x - (vertical ? 2.5 : 0), y: p.y - (vertical ? 0 : 2.5)))
        arrow.line(
          to: NSPoint(x: p.x - (vertical ? 0 : sign * 2), y: p.y + (vertical ? sign * 2 : 0)))
        arrow.line(to: NSPoint(x: p.x + (vertical ? 2.5 : 0), y: p.y + (vertical ? 0 : 2.5)))
        gradient.interpolatedColor(atLocation: direction == 1 ? 0 : 1).setFill()
        arrow.fill()
        border.setStroke()
        arrow.lineJoinStyle = .round
        arrow.stroke()
      }
      if theme == .glass { continue }
      s.draw(
        at: NSPoint(x: r.midX - size.width / 2, y: r.midY - size.height / 2), withAttributes: style)
    }
  }
}
