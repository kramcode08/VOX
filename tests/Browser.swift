import Cocoa

// Only used with the disposable profile and local fixture in browser.sh.
@main struct BrowserTest {
  static func main() throws {
    let pid = pid_t(CommandLine.arguments[1])!
    let mode = CommandLine.arguments[2]
    guard let browser = NSRunningApplication(processIdentifier: pid),
      ["com.brave.Browser", "com.google.Chrome"].contains(browser.bundleIdentifier ?? "")
    else { exit(2) }
    if NSWorkspace.shared.frontmostApplication?.processIdentifier != pid {
      _ = browser.activate(options: [])
      Thread.sleep(forTimeInterval: 0.45)
    }
    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else {
      print("Test browser not in front")
      exit(2)
    }
    let app = AXUIElementCreateApplication(pid)
    func testWindow(_ title: String) -> Bool {
      var window: CFTypeRef?
      var current: CFTypeRef?
      guard
        AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window)
          == .success, let window,
        AXUIElementCopyAttributeValue(
          window as! AXUIElement, kAXTitleAttribute as CFString, &current)
          == .success
      else { return false }
      return (current as? String)?.contains(title) == true
    }

    let reject = mode == "selection" || mode == "password"
    var result = "pending"
    let target: Insertion
    do {
      target = try Insertion { result = $0 }
    } catch {
      guard reject, testWindow("VOX offline composer") else {
        print(error)
        exit(1)
      }
      print(mode, "rejected", error)
      return
    }
    guard !reject, testWindow("VOX offline composer"), target.valid() else {
      print("Unexpected target for", mode)
      exit(1)
    }
    target.add("Hello, kaise ho? 42\n1. First\n2. Second")
    if mode == "move" {
      RunLoop.main.run(until: Date().addingTimeInterval(2.8))
      guard !target.valid(), testWindow("VOX offline composer") else { exit(1) }
      print("Cursor move rejected")
      return
    }
    target.flush { result = "verified" }
    RunLoop.main.run(until: Date().addingTimeInterval(1.8))
    let exact = testWindow("VOX passed")
    print(mode, result, "DOM match:", exact)
    guard exact, result == "verified" else { exit(1) }
  }
}
