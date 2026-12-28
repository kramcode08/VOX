import Cocoa

@main struct Integration {
  static func main() {
    guard let front = NSWorkspace.shared.frontmostApplication,
      String(front.processIdentifier) == CommandLine.arguments[1]
    else {
      print("Test editor not frontmost")
      exit(1)
    }
    do {
      let target = try Insertion {
        print($0)
        exit(1)
      }
      guard !CommandLine.arguments.contains("select") else {
        print("Selection not rejected")
        exit(1)
      }
      target.add("voice")
      target.add(CommandLine.arguments.contains("single") ? " हिंदी" : " हिंदी\nnext")
      target.flush {
        print("insert verified")
        exit(0)
      }
      RunLoop.main.run(until: Date().addingTimeInterval(2))
      exit(1)
    } catch {
      print(error)
      if !CommandLine.arguments.contains("select") { exit(1) }
    }
  }
}
