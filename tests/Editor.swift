import Cocoa

@main struct Editor {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let main = NSMenu()
    main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = NSMenu(title: "App")
    let edit = NSMenu(title: "Edit")
    edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
    app.mainMenu = main
    let window = NSWindow(
      contentRect: NSRect(x: 160, y: 180, width: 440, height: 150), styleMask: [.titled],
      backing: .buffered, defer: false)
    window.title = "VOX • Disposable insertion test"
    let text = NSView(frame: window.contentView!.bounds)
    let field = NSTextField(frame: NSRect(x: 10, y: 60, width: 410, height: 36))
    let view = NSTextView(frame: text.bounds)
    let single = CommandLine.arguments.contains("single")
    let value = "left  right"
    if single {
      field.stringValue = value
      text.addSubview(field)
    } else {
      view.isRichText = false
      view.string = value
      text.addSubview(view)
    }
    window.contentView = text
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    window.makeFirstResponder(single ? field : view)
    let range = NSRange(location: 5, length: CommandLine.arguments.contains("select") ? 2 : 0)
    if single { field.currentEditor()?.selectedRange = range } else { view.selectedRange = range }
    let moved = CommandLine.arguments.contains("move")
    let cancel = CommandLine.arguments.contains("cancel")
    if moved {
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
        view.selectedRange = NSRange(location: 1, length: 0)
      }
    }
    let list = CommandLine.arguments.contains("list")
    let pipeline = CommandLine.arguments.contains("pipeline") || list
    DispatchQueue.main.asyncAfter(deadline: .now() + (pipeline ? 17 : 4)) {
      let final = single ? field.stringValue : view.string
      if list {
        let lines = final.lowercased().components(separatedBy: "\n")
        let ok =
          lines.count == 3 && lines[0].hasPrefix("left ") && lines[1].hasPrefix("1. ")
          && lines[1].contains("dentist") && lines[2].hasPrefix("2. ") && lines[2].contains("email")
          && lines[2].hasSuffix(" right")
        print("List arrived on separate lines with surrounding text intact:", ok)
        exit(ok ? 0 : 1)
      }
      if pipeline {
        let words = final.lowercased()
        let ok =
          words.hasPrefix("left ") && words.hasSuffix(" right")
          && words.contains("country can do for you")
          && words.contains("you can do for your country")
          && words.components(separatedBy: "country").count == 3
        print("Received expected phrases and preserved context:", ok)
        exit(ok ? 0 : 1)
      }
      let piece = single ? "voice हिंदी" : "voice हिंदी\nnext"
      let expected = range.length == 0 && !moved && !cancel ? "left " + piece + " right" : value
      print(final == expected ? "editor passed" : "editor failed")
      exit(final == expected ? 0 : 1)
    }
    app.run()
  }
}
