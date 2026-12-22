import Carbon
import Cocoa

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
  var v: CFTypeRef?
  AXUIElementCopyAttributeValue(e, name as CFString, &v)
  return v
}
func axFrame(_ e: AXUIElement) -> CGRect? {
  guard let a = attr(e, "AXPosition"), let b = attr(e, "AXSize"),
    CFGetTypeID(a) == AXValueGetTypeID(), CFGetTypeID(b) == AXValueGetTypeID()
  else { return nil }
  var p = CGPoint.zero
  var s = CGSize.zero
  AXValueGetValue(a as! AXValue, .cgPoint, &p)
  AXValueGetValue(b as! AXValue, .cgSize, &s)
  return CGRect(origin: p, size: s)
}
func targets(_ pid: pid_t, _ screen: CGRect) -> [CGRect] {
  let a = AXUIElementCreateApplication(pid)
  AXUIElementSetMessagingTimeout(a, 0.15)
  guard let w = attr(a, "AXFocusedWindow") ?? attr(a, "AXMainWindow") else { return [] }
  var queue = [(w as! AXUIElement, screen)]
  var hits = [CGRect]()
  let end = ProcessInfo.processInfo.systemUptime + 1.4
  let roles: Set<String> = [
    "AXButton", "AXLink", "AXTextField", "AXTextArea", "AXCheckBox", "AXRadioButton",
    "AXPopUpButton", "AXComboBox", "AXDisclosureTriangle", "AXMenuButton", "AXTab", "AXCell",
    "AXRow", "AXSlider", "AXSwitch",
  ]
  var index = 0
  while index < queue.count && index < 4500 && ProcessInfo.processInfo.systemUptime < end {
    let (e, clip) = queue[index]
    index += 1
    var childClip = clip
    var data: CFArray?
    let names = ["AXRole", "AXPosition", "AXSize", "AXEnabled", "AXChildren", "AXHidden"]
    guard AXUIElementCopyMultipleAttributeValues(e, names as CFArray, [], &data) == .success,
      let vs = data as? [AnyObject], vs.count == 6, vs[5] as? Bool != true
    else { continue }
    var p = CGPoint.zero
    var size = CGSize.zero
    if CFGetTypeID(vs[1]) == AXValueGetTypeID(), CFGetTypeID(vs[2]) == AXValueGetTypeID() {
      AXValueGetValue(vs[1] as! AXValue, .cgPoint, &p)
      AXValueGetValue(vs[2] as! AXValue, .cgSize, &size)
      let rect = CGRect(origin: p, size: size)
      if !rect.isEmpty && !rect.intersects(clip) { continue }
      if let role = vs[0] as? String,
        ["AXWindow", "AXScrollArea", "AXWebArea", "AXList", "AXTable", "AXOutline"].contains(role),
        !rect.isEmpty
      {
        childClip = clip.intersection(rect)
      }
      if let role = vs[0] as? String, roles.contains(role), vs[3] as? Bool != false,
        size.width > 3 && size.height > 3, clip.contains(CGPoint(x: rect.midX, y: rect.midY)),
        !hits.contains(where: { abs($0.midX - rect.midX) < 10 && abs($0.midY - rect.midY) < 10 })
      {
        hits.append(rect)
      }
    }
    if let children = vs[4] as? [AXUIElement] {
      queue += children.prefix(4500).map { ($0, childClip) }
    }
  }
  return hits.sorted { ($0.midY, $0.midX) < ($1.midY, $1.midX) }
}
// Accessibility and CGEvent use global coordinates with the origin at the top left.
func scrollRegion(_ pid: pid_t) -> (CGRect, AXUIElement?)? {
  let app = AXUIElementCreateApplication(pid)
  AXUIElementSetMessagingTimeout(app, 0.12)
  guard let w = attr(app, "AXFocusedWindow") ?? attr(app, "AXMainWindow") else { return nil }
  let window = w as! AXUIElement
  guard let bounds = axFrame(window) else { return nil }
  var selected: AXUIElement?
  var queue = [window]
  var index = 0
  var best = CGRect.zero
  let deadline = ProcessInfo.processInfo.systemUptime + 0.35
  while index < queue.count && index < 400 && ProcessInfo.processInfo.systemUptime < deadline {
    let e = queue[index]
    index += 1
    let role = attr(e, "AXRole") as? String
    if role == "AXScrollArea" || role == "AXWebArea" {
      if let f = axFrame(e) {
        let r = f.intersection(bounds)
        if !r.isEmpty && r.width * r.height > best.width * best.height {
          best = r
          selected = e
        }
      }
      continue
    }
    if let children = attr(e, "AXChildren") as? [AXUIElement] { queue += children.prefix(400) }
  }
  return (best.isEmpty ? bounds : best, selected)
}
