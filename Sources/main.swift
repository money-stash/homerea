import Carbon
import Cocoa

func tr(_ uk: String, _ en: String) -> String {
  Locale.preferredLanguages.first?.hasPrefix("uk") == true ? uk : en
}

let app = NSApplication.shared
let controller = Controller()
if CommandLine.arguments.contains("--test") {
  for n in Array(0...200) + [400, 576, 577, 677, 4500] {
    let codes = labels(n).sorted()
    precondition(codes.count == n)
    for (a, b) in zip(codes, codes.dropFirst()) { precondition(!b.hasPrefix(a)) }
    if n > 14 { precondition(codes.contains { $0.count == 1 } && codes.contains { $0.count == 2 }) }
  }
  precondition(
    labels(44).prefix(14) == [
      "F", "J", "K", "L", "E", "W", "C", "M", "P", "G", "H", "SS", "SA", "SD",
    ])
  print("Label tests passed")

  exit(0)
}
controller.start()
app.run()
