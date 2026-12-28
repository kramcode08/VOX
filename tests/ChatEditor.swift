import Cocoa
import WebKit

// An isolated, offline rich-text composer. Nothing is sent or saved.
@main final class ChatEditor: NSObject, WKNavigationDelegate {
  let window = NSWindow(
    contentRect: NSRect(x: 160, y: 180, width: 470, height: 160), styleMask: [.titled],
    backing: .buffered, defer: false)
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let main = NSMenu()
    main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = NSMenu(title: "App")
    let edit = NSMenu(title: "Edit")
    edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
    app.mainMenu = main
    let delegate = ChatEditor()
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = .nonPersistent()
    let web = WKWebView(frame: delegate.window.contentView!.bounds, configuration: configuration)
    web.navigationDelegate = delegate
    delegate.window.contentView = web
    delegate.window.title = "VOX • Offline composer test"
    delegate.window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    let mode = CommandLine.arguments[1]
    web.loadHTMLString(
      """
      \(mode == "chatPlain" ? "<textarea rows='5' spellcheck='false'></textarea>" : "<div role='textbox' contenteditable='true' spellcheck='false' style='white-space:pre-wrap;min-height:90px'></div>")
      <script>
        const box = document.querySelector('textarea,div');
        // Verify actual rendered positions, independent of the separator representation.
        function linePositions() {
          const walker = document.createTreeWalker(box, NodeFilter.SHOW_TEXT);
          const ys = [];
          for (let node; node = walker.nextNode();) {
            for (const m of node.data.matchAll(\(mode == "chatDigits" || mode == "chatCount" ? "/[123]/g" : "/[123][.]/g"))) {
              const range = new Range();
              range.setStart(node, m.index);
              range.setEnd(node, m.index + 1);
              ys.push(range.getBoundingClientRect().top);
            }
          }
          return ys;
        }
        let enter = 0, attempts = 0, breaks = 0;
        box.addEventListener('paste', e => {
          if(e.clipboardData.getData('text/plain') !== String.fromCharCode(10)) {
            e.preventDefault();
            breaks = -100;
          } else { breaks++; }
        });
        box.addEventListener('beforeinput', e => {
          attempts++;
          if (\(mode == "chatBlocked")) e.preventDefault();
          if (\(mode == "chatDelay") && attempts === 1) {
            e.preventDefault();
            setTimeout(() => document.execCommand("insertText", false, e.data), 600);
          }
        });
        box.addEventListener('keydown', e => { if (e.key === 'Enter' || e.keyCode === 13) { enter++; e.preventDefault(); } });
      </script>
      """, baseURL: nil)
    withExtendedLifetime(delegate) { app.run() }
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    window.makeFirstResponder(webView)
    webView.evaluateJavaScript("box.focus();")
    let ordered = CommandLine.arguments.contains("chatOrder")
    let plain = CommandLine.arguments.contains("chatPlain")
    let digits =
      plain || CommandLine.arguments.contains("chatDigits")
      || CommandLine.arguments.contains("chatCount")
    let three = digits || ordered || CommandLine.arguments.contains("chatThree")
    let speech =
      !plain && (three && !CommandLine.arguments.contains("chatDigits"))
      || CommandLine.arguments.contains("chatList")
    DispatchQueue.main.asyncAfter(deadline: .now() + (speech ? 18 : 5)) {
      webView.evaluateJavaScript(
        "[box.value ?? box.innerText,attempts,linePositions(),enter,breaks]"
      ) { obj, _ in
        let items = obj as? [Any]
        let expected = digits ? "1\n2\n3" : "Hello, kaise ho? 42\n1. First\n2. Second"
        var result = (items?.first as? String) ?? ""
        // WebKit sometimes adds trailing empty block placeholders. Preserve all
        // internal line breaks and check actual row locations independently.
        if plain {
          let ok = result == expected && items?[3] as? Int == 0 && items?[4] as? Int == 2
          print("Plain multiline value exactly three rows:", ok)
          exit(ok ? 0 : 1)
        }
        let original = result.count
        while result.last == "\n" { result.removeLast() }
        let pastes = items?[4] as? Int ?? -1
        let blocked = CommandLine.arguments.contains("chatBlocked")
        let safe = items?[3] as? Int == 0 && pastes == (blocked ? 0 : ordered ? 3 : 2)
        print("Verified newline pastes:", pastes, "trailing line feeds:", original - result.count)
        let ys = items?[2] as? [Double] ?? []
        let separate = ys.count == (three ? 3 : 2) && zip(ys, ys.dropFirst()).allSatisfy { $0 < $1 }
        if speech && !digits {
          let lines = result.lowercased().components(separatedBy: "\n")
          let list = three && !ordered ? lines : Array(lines.dropFirst())
          let ok =
            separate && safe && lines.count == (ordered ? 4 : 3)
            && list[0].hasPrefix("1. ") && list[0].contains("dentist")
            && list[1].hasPrefix("2. ") && list[1].contains("email")
            && (!three || (list[2].hasPrefix("3. ") && list[2].contains("milk")))
          print("Rendered marker offsets:", ys)
          print("Spoken list reached offline composer without Return:", ok)
          exit(ok ? 0 : 1)
        }
        let ok =
          safe
          && (blocked ? result.isEmpty && items?[1] as? Int == 1 : separate && result == expected)
        print("Composer matched:", ok, "length:", result.utf16.count)
        exit(ok ? 0 : 1)
      }
    }
  }
}
