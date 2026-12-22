import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 360, height: 180), styleMask: [.titled],
  backing: .buffered, defer: false)
class Handler: NSObject {
  @objc func clicked() {
    print("PASS click")
    exit(0)
  }
}
let handler = Handler()
let b = NSButton(title: "Test homerea", target: handler, action: #selector(Handler.clicked))
b.frame = NSRect(x: 100, y: 70, width: 160, height: 40)
w.contentView?.addSubview(b)
w.center()
w.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
func press(_ code: UInt16, _ flags: CGEventFlags = []) {
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    event.flags = flags
    event.post(tap: .cghidEventTap)
  }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
  guard app.isActive else {
    print("inactive")
    exit(1)
  }
  press(37, [.maskShift, .maskCommand])
}
DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
  let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, 0) as! [[String: Any]]
  guard app.isActive,
    windows.contains(where: {
      $0["kCGWindowOwnerName"] as? String == "homerea" && ($0["kCGWindowLayer"] as? Int ?? 0) > 100
    })
  else {
    print("no overlay")
    exit(1)
  }
  print("overlay visible")
  press(1)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
  print("no click")
  exit(1)
}
app.run()
