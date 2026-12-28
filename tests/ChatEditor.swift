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
    let speech = CommandLine.arguments.contains("chatList")
    DispatchQueue.main.asyncAfter(deadline: .now() + (speech ? 18 : 5)) {
      webView.evaluateJavaScript("[box.innerText,attempts,enter]") { obj, _ in
        let items = obj as? [Any]
        let expected = "Hello, kaise ho? 42\n1. First\n2. Second"
        let result = ((items?.first as? String) ?? "").replacingOccurrences(
          of: "\u{2028}", with: "\n")
        if speech {
          let lines = result.lowercased().components(separatedBy: "\n")
          let ok =
            items?.last as? Int == 0 && lines.count == 3
            && lines[1].hasPrefix("1. ") && lines[1].contains("dentist")
            && lines[2].hasPrefix("2. ") && lines[2].contains("email")
          print("Spoken list reached offline composer without Return:", ok)
          exit(ok ? 0 : 1)
        }
        let blocked = CommandLine.arguments.contains("chatBlocked")
        let ok =
          items?.last as? Int == 0
          && (blocked ? result.isEmpty && items?[1] as? Int == 1 : result == expected)
        print("Composer matched:", ok, "length:", result.utf16.count)
        exit(ok ? 0 : 1)
      }
    }
  }
}
