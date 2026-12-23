import Carbon
import Cocoa

class Controller: NSObject {
  let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  let panel = Panel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  var registrations: [EventHotKeyRef?] = [nil, nil]
  var shortcuts = [Shortcut(0), Shortcut(1)]
  var recording: Int?
  var recorders = [NSButton]()
  let help = NSTextField(labelWithString: "")
  var scrolling = false
  var pendingG: TimeInterval?
  var scrollElement: AXUIElement?
  func jump(bottom: Bool) {
    if let element = scrollElement, let bar = attr(element, "AXVerticalScrollBar"),
      CFGetTypeID(bar) == AXUIElementGetTypeID()
    {
      let slider = bar as! AXUIElement
      let value =
        attr(slider, bottom ? "AXMaxValue" : "AXMinValue") as? NSNumber
        ?? NSNumber(value: bottom ? 1 : 0)
      if AXUIElementSetAttributeValue(slider, "AXValue" as CFString, value) == .success { return }
    }
    // Custom views and browsers may not expose a writable scroll bar.
    wheel((bottom != reversed) ? 1_000_000 : -1_000_000)
  }
  func wheel(_ delta: Int32) {
    let event = CGEvent(
      scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: delta, wheel2: 0,
      wheel3: 0)
    event?.location = scrollPoint
    event?.flags = []
    event?.post(tap: .cghidEventTap)
  }
  var scrollPoint = CGPoint.zero
  var area = CGRect.zero, items = [CGRect](), codes = [String](), prefix = ""
  var grid = false, depth = 0, generation = 0
  var pid: pid_t = 0
  let prefs = UserDefaults.standard
  var settingsWindow: NSWindow?
  var reversed: Bool { prefs.bool(forKey: "reverseJK") }
  var step: Int32 { Int32([45, 90, 150, 240][speedIndex]) }
  var labelSize: CGFloat { [9, 10, 12, 14][sizeIndex] }

  var hintStyle: HintStyle { HintStyle(rawValue: prefs.integer(forKey: "hintStyle")) ?? .yellow }
  @objc func settings() {
    if panel.isVisible { stop() }
    if settingsWindow == nil {
      let w = PreferencesWindow(
        contentRect: NSRect(x: 0, y: 0, width: 336, height: 318),
        styleMask: [.titled, .closable], backing: .buffered, defer: false)
      w.title = tr("homerea — Налаштування", "homerea — Settings")
      w.isReleasedWhenClosed = false
      w.center()
      let rows = [
        (tr("Клавіші", "Scroll keys"), ["K ↑     J ↓", "J ↑     K ↓"]),
        (
          tr("Прокрутка", "Scroll speed"),
          [
            tr("Повільна", "Slow"), tr("Звичайна", "Normal"), tr("Швидка", "Fast"),
            tr("Дуже швидка", "Very fast"),
          ]
        ),
        (tr("Розмір міток", "Hint size"), ["9 pt", "10 pt", "12 pt", "14 pt"]),
        (
          tr("Стиль міток", "Hint style"),
          [tr("Жовтий", "Yellow"), tr("Темний", "Dark"), "Liquid Glass"]
        ),
      ]
      for (i, row) in rows.enumerated() {
        let y = 184 - i * 40
        let label = NSTextField(labelWithString: row.0)
        label.frame = NSRect(x: 21, y: y + 4, width: 120, height: 20)
        let popup = NSPopUpButton(frame: NSRect(x: 144, y: y, width: 174, height: 28))
        popup.addItems(withTitles: row.1)
        popup.selectItem(at: [reversed ? 1 : 0, speedIndex, sizeIndex, hintStyle.rawValue][i])
        popup.tag = i
        popup.target = self
        popup.action = #selector(changePreference(_:))
        w.contentView?.addSubview(label)
        w.contentView?.addSubview(popup)
      }
      for (i, title) in [tr("Режим кліків", "Click mode"), tr("Режим скролу", "Scroll mode")]
        .enumerated()
      {
        let y = 270 - i * 40
        let label = NSTextField(labelWithString: title)
        label.frame = NSRect(x: 21, y: y + 4, width: 120, height: 20)
        let button = NSButton(
          title: shortcuts[i].title, target: self, action: #selector(record(_:)))
        button.tag = i
        button.frame = NSRect(x: 139, y: y - 2, width: 183, height: 32)
        recorders.append(button)
        w.contentView?.addSubview(label)
        w.contentView?.addSubview(button)
      }
      help.font = .systemFont(ofSize: 12)
      help.textColor = .secondaryLabelColor
      help.frame = NSRect(x: 21, y: 17, width: 304, height: 22)
      w.contentView?.addSubview(help)
      finishRecording()
      settingsWindow = w
    }
    NSApp.activate(ignoringOtherApps: true)
    settingsWindow?.makeKeyAndOrderFront(nil)
  }
  @objc func changePreference(_ sender: NSPopUpButton) {
    if sender.tag == 0 {
      prefs.set(sender.indexOfSelectedItem == 1, forKey: "reverseJK")
    } else {
      prefs.set(sender.indexOfSelectedItem, forKey: ["speed", "size", "hintStyle"][sender.tag - 1])
    }
  }
  var speedIndex: Int { min(3, max(0, prefs.integer(forKey: "speed"))) }
  var sizeIndex: Int { min(3, max(0, prefs.integer(forKey: "size"))) }
  func start() {
    prefs.register(defaults: ["speed": 1, "size": 1, "reverseJK": false])
    status.button?.title = "homerea"
    let menu = NSMenu()
    menu.addItem(
      withTitle: tr("Показати мітки   ⇧⌘L", "Show hints   ⇧⌘L"), action: #selector(show),
      keyEquivalent: ""
    ).target = self
    menu.addItem(
      withTitle: tr("Прокрутка   ⇧⌘J", "Scroll   ⇧⌘J"), action: #selector(toggleScroll),
      keyEquivalent: ""
    ).target = self
    menu.addItem(
      withTitle: tr("Пробіл — сітка  ·  Esc — скасувати", "Space — grid  ·  Esc — cancel"),
      action: nil, keyEquivalent: "")
    menu.addItem(.separator())
    menu.addItem(
      withTitle: tr("Налаштування…", "Settings…"), action: #selector(settings), keyEquivalent: ","
    ).target = self
    menu.addItem(
      withTitle: tr("Вийти з homerea", "Quit homerea"),
      action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    status.menu = menu
    panel.level = .screenSaver
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentView = Overlay()
    var kind = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, _ in
        var id = EventHotKeyID()
        guard
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr
        else { return OSStatus(eventNotHandledErr) }
        if let i = controller.recording {
          controller.finishRecording(
            i == Int(id.id) - 1
              ? tr("Комбінацію залишено.", "Shortcut unchanged.")
              : tr("Ця комбінація вже використовується.", "Shortcut already in use."))
          return noErr
        }
        if id.id == 2 { controller.toggleScroll() } else { controller.show() }
        return noErr
      }, 1, &kind, nil, nil)
    for i in 0...1 where !bind(i, shortcuts[i]) {
      let alert = NSAlert()
      alert.messageText =
        tr("Комбінація ", "Shortcut ") + shortcuts[i].title
        + tr(
          " зайнята. Зміни її в homerea → Налаштування.",
          " is taken. Open homerea → Settings to change it.")
      alert.runModal()
    }
    finishRecording()
    if !AXIsProcessTrusted() { permission() }
  }
  func permission() {
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
  }
  func stop() {
    pendingG = nil
    scrollElement = nil
    scrolling = false
    generation += 1
    panel.orderOut(nil)
    (panel.contentView as? Overlay)?.clearGlass()
    prefix = ""
    items = []
    codes = []
  }
  @objc func toggleScroll() {
    if scrolling {
      stop()
      return
    }
    if panel.isVisible { stop() }
    guard AXIsProcessTrusted() else {
      permission()
      return
    }
    guard let owner = NSWorkspace.shared.frontmostApplication?.processIdentifier,
      let (region, element) = scrollRegion(owner)
    else {
      NSSound.beep()
      return
    }
    let top = NSScreen.screens[0].frame.height
    func visible(_ screen: NSScreen) -> CGRect {
      let f = screen.frame
      return region.intersection(
        CGRect(x: f.minX, y: top - f.maxY, width: f.width, height: f.height))
    }
    guard
      let screen = NSScreen.screens.max(by: {
        let a = visible($0)
        let b = visible($1)
        return a.width * a.height < b.width * b.height
      }), !visible(screen).isEmpty
    else { return }
    let r = visible(screen)
    scrollPoint = CGPoint(x: r.midX, y: r.midY)
    scrollElement = element
    pid = owner
    scrolling = true
    panel.setFrame(screen.frame, display: false)
    (panel.contentView as? Overlay)?.refresh()
    panel.makeKeyAndOrderFront(nil)
  }
  @objc func show() {
    if scrolling { stop() }
    if panel.isVisible {
      stop()
      return
    }
    guard AXIsProcessTrusted() else {
      permission()
      return
    }
    guard let front = NSWorkspace.shared.frontmostApplication else { return }
    pid = front.processIdentifier
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 0.15)
    guard let current = attr(app, "AXFocusedWindow") ?? attr(app, "AXMainWindow"),
      let window = axFrame(current as! AXUIElement), !window.isEmpty
    else { return }
    let top = NSScreen.screens[0].frame.height
    func flip(_ f: CGRect) -> CGRect {
      CGRect(x: f.minX, y: top - f.maxY, width: f.width, height: f.height)
    }
    let regions = NSScreen.screens.map { window.intersection(flip($0.frame)) }.filter {
      !$0.isEmpty
    }
    guard let visible = regions.max(by: { $0.width * $0.height < $1.width * $1.height }) else {
      return
    }
    area = visible
    panel.setFrame(flip(area), display: false)
    generation += 1
    let token = generation
    let box = area
    let owner = pid
    grid = false
    prefix = ""
    panel.makeKeyAndOrderFront(nil)
    DispatchQueue.global(qos: .userInitiated).async {
      let result = targets(owner, box)
      DispatchQueue.main.async {
        guard token == self.generation && !self.grid else { return }
        if result.isEmpty { self.cells(box, 0) } else { self.render(result) }
      }
    }
  }
  func render(_ list: [CGRect]) {
    items = list
    codes = labels(list.count)
    prefix = ""
    (panel.contentView as? Overlay)?.refresh()
  }
  func cells(_ box: CGRect, _ level: Int) {
    grid = true
    depth = level
    let cols = level == 0 ? 12 : 5
    let rows = level == 0 ? 8 : 4
    let w = box.width / CGFloat(cols)
    let h = box.height / CGFloat(rows)
    var list = [CGRect]()
    for y in 0..<rows {
      for x in 0..<cols {
        list.append(
          CGRect(x: box.minX + CGFloat(x) * w, y: box.minY + CGFloat(y) * h, width: w, height: h))
      }
    }
    render(list)
  }
  func type(_ input: NSEvent) {
    let key = input.keyCode
    if key == 53 {
      stop()
      return
    }
    if scrolling {
      guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else {
        stop()
        return
      }
      if key == 5 && input.isARepeat { return }
      let previous = pendingG
      pendingG = nil
      if key == 5 && input.modifierFlags.intersection([.command, .control, .option]).isEmpty {
        if input.modifierFlags.contains(.shift) {
          jump(bottom: true)
        } else if let previous, input.timestamp - previous <= 1.0 {
          jump(bottom: false)
        } else {
          pendingG = input.timestamp
        }
      } else if key == 38 || key == 40 {
        wheel((key == 38) != reversed ? step : -step)
      }
      return
    }
    if key == 49 {
      cells(area, 0)
      return
    }
    if key == 51 {
      if !prefix.isEmpty { prefix.removeLast() } else if grid { cells(area, 0) }
      (panel.contentView as? Overlay)?.refresh()
      return
    }
    guard let k = keys.firstIndex(of: Int(key)) else { return }
    let next = prefix + String(letters[k])
    guard let i = codes.firstIndex(where: { $0.hasPrefix(next) }) else {
      NSSound.beep()
      return
    }
    prefix = next
    (panel.contentView as? Overlay)?.refresh()
    guard codes[i] == next else { return }
    let rect = items[i]
    if grid && depth == 0 {
      cells(rect, 1)
      return
    }
    let pt = CGPoint(x: rect.midX, y: rect.midY)
    let owner = pid
    stop()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
      guard NSWorkspace.shared.frontmostApplication?.processIdentifier == owner else { return }
      for t: CGEventType in [.mouseMoved, .leftMouseDown, .leftMouseUp] {
        let event = CGEvent(
          mouseEventSource: nil, mouseType: t, mouseCursorPosition: pt, mouseButton: .left)
        event?.flags = []
        event?.post(tap: .cghidEventTap)
      }
    }
  }
}
