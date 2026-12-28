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
      <div role="textbox" contenteditable="true" spellcheck="false" style="white-space:pre-wrap;min-height:90px"></div>
      <script>
        const box = document.querySelector('div');
        // Verify actual rendered positions, independent of the separator representation.
        function linePositions() {
          const walker = document.createTreeWalker(box, NodeFilter.SHOW_TEXT);
          const ys = [];
          for (let node; node = walker.nextNode();) {
            for (const m of node.data.matchAll(/[123][.]/g)) {
              const range = new Range();
              range.setStart(node, m.index);
              range.setEnd(node, m.index + 1);
              ys.push(range.getBoundingClientRect().top);
            }
          }
          return ys;
        }
        let enter = 0, attempts = 0;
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
    let three = ordered || CommandLine.arguments.contains("chatThree")
    let speech = three || CommandLine.arguments.contains("chatList")
    DispatchQueue.main.asyncAfter(deadline: .now() + (speech ? 18 : 5)) {
      webView.evaluateJavaScript("[box.innerText,attempts,linePositions(),enter]") { obj, _ in
        let items = obj as? [Any]
        let expected = "Hello, kaise ho? 42\n1. First\n2. Second"
        let result = ((items?.first as? String) ?? "").replacingOccurrences(
          of: "\u{2028}", with: "\n")
        let ys = items?[2] as? [Double] ?? []
        let separate = ys.count == (three ? 3 : 2) && zip(ys, ys.dropFirst()).allSatisfy { $0 < $1 }
        if speech {
          let lines = result.lowercased().components(separatedBy: "\n")
          let list = three && !ordered ? lines : Array(lines.dropFirst())
          let ok =
            separate && items?.last as? Int == 0 && lines.count == (ordered ? 4 : 3)
            && list[0].hasPrefix("1. ") && list[0].contains("dentist")
            && list[1].hasPrefix("2. ") && list[1].contains("email")
            && (!three || (list[2].hasPrefix("3. ") && list[2].contains("milk")))
          print("Rendered marker offsets:", ys)
          print("Spoken list reached offline composer without Return:", ok)
          exit(ok ? 0 : 1)
        }
        let blocked = CommandLine.arguments.contains("chatBlocked")
        let ok =
          items?.last as? Int == 0
          && (blocked ? result.isEmpty && items?[1] as? Int == 1 : separate && result == expected)
        print("Composer matched:", ok, "length:", result.utf16.count)
        exit(ok ? 0 : 1)
      }
    }
  }
}
