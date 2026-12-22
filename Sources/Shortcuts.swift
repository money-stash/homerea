import Carbon
import Cocoa

struct Shortcut: Equatable {
  let code: UInt32
  let mods: UInt32
  static let names = Dictionary(uniqueKeysWithValues: zip(keys, letters.map(String.init)))
    .merging([
      18: "1", 19: "2", 20: "3", 21: "4", 23: "5", 22: "6", 26: "7", 28: "8", 25: "9", 29: "0",
      49: "Space", 123: "←", 124: "→", 125: "↓", 126: "↑", 43: ",", 47: ".", 44: "/", 41: ";",
      27: "-", 24: "=",
    ]) { a, _ in a }
  var title: String {
    var s = ""
    for (flag, symbol) in [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")] {
      if mods & UInt32(flag) != 0 { s += symbol }
    }
    return s + (Self.names[Int(code)] ?? "?")
  }
  init(_ index: Int) {
    let value = UserDefaults.standard.array(forKey: "shortcut-\(index)") as? [UInt32]
    if let v = value, v.count == 2, Self.names[Int(v[0])] != nil {
      code = v[0]
      mods = v[1]
    } else {
      code = index == 0 ? 37 : 38
      mods = UInt32(cmdKey | shiftKey)
    }
  }
  init?(_ event: NSEvent) {
    code = UInt32(event.keyCode)
    var bits: UInt32 = 0
    for (flag, mask) in [
      (NSEvent.ModifierFlags.command, cmdKey), (.control, controlKey), (.option, optionKey),
      (.shift, shiftKey),
    ] {
      if event.modifierFlags.contains(flag) { bits |= UInt32(mask) }
    }
    guard bits & UInt32(cmdKey | optionKey | controlKey) != 0, Self.names[Int(code)] != nil else {
      return nil
    }
    mods = bits
  }
}
class PreferencesWindow: NSWindow {
  override func sendEvent(_ event: NSEvent) {
    if controller.recording != nil {
      if event.type == .keyDown {
        controller.capture(event)
        return
      }
      if event.type == .leftMouseDown { controller.finishRecording() }
    }
    super.sendEvent(event)
  }
  override func resignKey() {
    controller.finishRecording()
    super.resignKey()
  }
}
extension Controller {
  func bind(_ i: Int, _ key: Shortcut) -> Bool {
    var ref: EventHotKeyRef?
    guard
      RegisterEventHotKey(
        key.code, key.mods, EventHotKeyID(signature: 12345, id: UInt32(i + 1)),
        GetApplicationEventTarget(), 0, &ref) == noErr
    else { return false }
    if let previous = registrations[i] { UnregisterEventHotKey(previous) }
    registrations[i] = ref
    shortcuts[i] = key
    return true
  }
  func finishRecording(
    _ message: String = tr("Натисни комбінацію, щоб змінити її.", "Click a shortcut to change it.")
  ) {
    recording = nil
    help.stringValue = message
    for i in 0...1 {
      let title = shortcuts[i].title
      status.menu?.item(at: i)?.title =
        (i == 0 ? tr("Показати мітки   ", "Show hints   ") : tr("Прокрутка   ", "Scroll   "))
        + title
      if i < recorders.count { recorders[i].title = title }
    }
    status.button?.title = registrations.contains(where: { $0 == nil }) ? "homerea ⚠" : "homerea"
  }
  @objc func record(_ button: NSButton) {
    finishRecording(
      tr("Натисни нові клавіші або Esc для скасування.", "Press a new shortcut or Esc to cancel."))
    recording = button.tag
    button.title = tr("Введи комбінацію…", "Type shortcut…")
  }
  func capture(_ event: NSEvent) {
    guard let i = recording else { return }
    if event.keyCode == 53 {
      finishRecording()
      return
    }
    guard let key = Shortcut(event) else {
      help.stringValue = tr(
        "Додай ⌘, ⌥ або ⌃ до літери чи цифри.", "Use ⌘, ⌥ or ⌃ with a letter or number.")
      return
    }
    if key == shortcuts[i] && registrations[i] != nil {
      finishRecording()
      return
    }
    guard key != shortcuts[1 - i], bind(i, key) else {
      finishRecording(tr("Комбінація зайнята. Обери іншу.", "Shortcut in use. Try another."))
      return
    }
    prefs.set([key.code, key.mods], forKey: "shortcut-\(i)")
    finishRecording(tr("Збережено. Комбінація вже діє.", "Saved. Your shortcut is active."))
  }
}
