import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 600, height: 350), styleMask: [.titled],
  backing: .buffered, defer: false)
let scroll = NSScrollView(frame: NSRect(x: 100, y: 90, width: 300, height: 160))
let doc = NSView(frame: NSRect(x: 0, y: 0, width: 290, height: 1600))
for i in 0..<40 {
  let b = NSButton(title: String(i), target: nil, action: nil)
  b.frame = NSRect(x: 30, y: i * 40 + 4, width: 170, height: 32)
  doc.addSubview(b)
}
scroll.documentView = doc
w.contentView?.addSubview(scroll)
w.center()
w.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
scroll.contentView.scroll(to: CGPoint(x: 0, y: 720))
DispatchQueue.main.asyncAfter(deadline: .now() + 3) { exit(0) }
app.run()
