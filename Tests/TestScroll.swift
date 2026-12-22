import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 600, height: 350), styleMask: [.titled],
  backing: .buffered, defer: false)
let scroll = NSScrollView(frame: NSRect(x: 10, y: 10, width: 240, height: 320))
scroll.hasVerticalScroller = true
let doc = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 1800))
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
var start: CGFloat = 0
var afterJ: CGFloat = 0
DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
  start = y()
  send(38, [.maskCommand, .maskShift])
}
DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { send(38) }
DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
  afterJ = y()
  send(40)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) {
  send(53)
  print("start, J, K", start, afterJ, y())
  exit(afterJ < start && y() > afterJ ? 0 : 1)
}
app.run()
