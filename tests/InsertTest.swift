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
      let mode = CommandLine.arguments[2]
      let chat = mode.hasPrefix("chat")
      precondition(Insertion.isChat("com.openai.codex"))
      precondition(Insertion.isChat("com.openai.chat"))
      precondition(!Insertion.isChat("com.apple.TextEdit"))
      let target = try Insertion(forceChat: chat) {
        print($0)
        if mode == "chatPartial" && $0.contains("part of") { exit(0) }
        if mode == "move" && $0.contains("Cursor") { exit(0) }
        exit(mode == "chatBlocked" && $0.contains("didn’t advance") ? 0 : 1)
      }
      guard !CommandLine.arguments.contains("select") else {
        print("Selection not rejected")
        exit(1)
      }
      if mode == "chatDigits" || mode == "chatPlain" {
        target.add("1\n2\n3")
      } else if chat {
        target.add("Hello,")
        target.add(" kaise ho? 42\n1. First\n2. Second")
      } else {
        target.add("voice")
        target.add(CommandLine.arguments.contains("single") ? " हिंदी" : " हिंदी\nnext")
      }
      if mode == "cancel" {
        target.cancel()
        target.flush { fatalError("Cancelled insertion") }
        exit(0)
      }
      if mode == "move" { RunLoop.main.run(until: Date().addingTimeInterval(0.8)) }
      let watchdog = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in
        if !target.valid() {
          print("Watchdog stopped the edit")
          exit(1)
        }
      }
      target.flush {
        watchdog.invalidate()
        print("insert verified")
        exit(mode == "chatBlocked" || mode == "chatPartial" || mode == "move" ? 1 : 0)
      }
      RunLoop.main.run(until: Date().addingTimeInterval(3.5))
      exit(1)
    } catch {
      print(error)
      if !CommandLine.arguments.contains("select") { exit(1) }
    }
  }
}
