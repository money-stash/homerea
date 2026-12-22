import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 600, height: 350), styleMask: [.titled],
  backing: .buffered, defer: false)
let scroll = NSScrollView(frame: NSRect(x: 10, y: 10, width: 240, height: 320))
scroll.hasVerticalScroller = true
class Page: NSView { override var isFlipped: Bool { true } }
let doc = Page(frame: NSRect(x: 0, y: 0, width: 220, height: 80000))
scroll.documentView = doc
w.contentView?.addSubview(scroll)
w.center()
w.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
scroll.contentView.scroll(to: CGPoint(x: 0, y: 700))
func send(_ key: UInt16, _ flags: CGEventFlags = []) {
  guard app.isActive else { exit(1) }
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)!
    event.flags = flags
    event.post(tap: .cghidEventTap)
  }
}
func y() -> CGFloat { scroll.contentView.bounds.minY }
var single: CGFloat = 0
var top: CGFloat = 0
DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { send(38, [.maskCommand, .maskShift]) }
DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { send(5) }
DispatchQueue.main.asyncAfter(deadline: .now() + 1.45) {
  single = y()
  send(5)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
  top = y()
  send(5, .maskShift)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 2.65) {
  send(53)
  let end = doc.bounds.height - scroll.contentView.bounds.height
  print("g / gg / G / expected bottom", single, top, y(), end)
  exit(single == 700 && top == 0 && y() == end ? 0 : 1)
}
app.run()
