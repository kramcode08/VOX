import AppKit

@main struct Drag {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let domain = "test.vox.drag." + UUID().uuidString
    let prefs = UserDefaults(suiteName: domain)!
    defer { prefs.removePersistentDomain(forName: domain) }
    let hud = HUD(defaults: prefs)
    let initial = NSWorkspace.shared.frontmostApplication?.processIdentifier
    hud.togglePositioning()
    guard let win = app.windows.first(where: { $0.isVisible && $0.frame.size == HUD.barSize }),
      let view = win.contentView
    else { fatalError("Missing bar") }
    assert(!win.canBecomeKey && !win.canBecomeMain && !win.ignoresMouseEvents)
    let start = win.frame.origin
    func mouse(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat) -> NSEvent {
      NSEvent.mouseEvent(
        with: type, location: .init(x: x, y: y), modifierFlags: [], timestamp: 0,
        windowNumber: win.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
    }
    // Call only the view being tested. No mouse event is posted to macOS.
    view.mouseDown(with: mouse(.leftMouseDown, 50, 12))
    view.mouseDragged(with: mouse(.leftMouseDragged, 150, 92))
    view.mouseUp(with: mouse(.leftMouseUp, 50, 12))
    let moved = win.frame.origin
    assert(abs(moved.x - start.x - 100) < 1 && abs(moved.y - start.y - 80) < 1)
    hud.close()
    let restored = HUD(defaults: prefs)
    restored.togglePositioning()
    guard let reopened = app.windows.first(where: { $0.isVisible && $0.frame.size == HUD.barSize })
    else { fatalError() }
    assert(abs(reopened.frame.origin.x - moved.x) < 1 && abs(reopened.frame.origin.y - moved.y) < 1)
    restored.resetPosition()
    assert(reopened.frame.origin == start)
    assert(NSWorkspace.shared.frontmostApplication?.processIdentifier == initial)
    print("Drag callbacks, persistence, reset and nonactivation passed.")
    restored.close()
  }
}
