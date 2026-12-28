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
      precondition(Insertion.usesTyping("com.openai.codex"))
      precondition(Insertion.usesTyping("com.openai.chat"))
      precondition(!Insertion.usesTyping("com.apple.TextEdit"))
      let target = try Insertion(forceTyping: chat) {
        print($0)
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
      target.flush {
        print("insert verified")
        exit(mode == "chatBlocked" ? 1 : 0)
      }
      RunLoop.main.run(until: Date().addingTimeInterval(3.5))
      exit(1)
    } catch {
      print(error)
      if !CommandLine.arguments.contains("select") { exit(1) }
    }
  }
}
