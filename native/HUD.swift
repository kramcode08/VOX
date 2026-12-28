import Cocoa

final class HUD {
  private let panel = NSPanel(
    contentRect: NSRect(x: 0, y: 0, width: 366, height: 80),
    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
  private let label = NSTextField(labelWithString: "")
  private let caption = NSTextField(labelWithString: "")
  private let wave = Wave(frame: NSRect(x: 200, y: 43, width: 142, height: 24))
  private var revision = 0
  init() {
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    panel.isExcludedFromWindowsMenu = true
    panel.isRestorable = false
    let surface = NSVisualEffectView(frame: panel.contentView!.bounds)
    surface.material = .hudWindow
    surface.appearance = NSAppearance(named: .darkAqua)
    surface.state = .active
    surface.wantsLayer = true
    surface.layer?.cornerRadius = 25
    surface.layer?.backgroundColor = NSColor(calibratedWhite: 0.055, alpha: 0.74).cgColor
    surface.layer?.masksToBounds = true
    surface.layer?.borderWidth = 1
    surface.layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
    panel.contentView = surface
    label.frame = NSRect(x: 20, y: 44, width: 178, height: 21)
    label.font = .systemFont(ofSize: 14, weight: .semibold)
    label.textColor = Wave.mint
    caption.frame = NSRect(x: 20, y: 13, width: 326, height: 23)
    caption.font = .systemFont(ofSize: 14)
    caption.textColor = .white
    caption.lineBreakMode = .byTruncatingHead
    caption.maximumNumberOfLines = 1
    for view in [label, caption, wave] { surface.addSubview(view) }
  }
  func show(_ title: String, _ line: String = "", active: Bool = false) {
    revision += 1
    label.stringValue = "VOX    " + title
    caption.lineBreakMode = title == "Check VOX" ? .byTruncatingTail : .byTruncatingHead
    caption.stringValue = line
    caption.toolTip = nil
    wave.isHidden = !active
    if !panel.isVisible {
      let screen =
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
      if let bounds = screen?.visibleFrame {
        panel.setFrameOrigin(.init(x: bounds.midX - 183, y: bounds.minY + 30))
      }
      panel.alphaValue = 0
      panel.orderFrontRegardless()
    }
    panel.animator().alphaValue = 1
  }
  func level(_ value: Double) { wave.add(value) }
  func text(_ value: String) { caption.stringValue = value }
  func close() {
    revision += 1
    caption.stringValue = ""
    panel.orderOut(nil)
    wave.reset()
  }
  func notice(_ message: String, success: Bool = false) {
    close()
    show(success ? "✓  Done" : "Check VOX", message)
    let id = revision
    DispatchQueue.main.asyncAfter(deadline: .now() + (success ? 0.55 : 4.5)) {
      if self.revision == id { self.close() }
    }
  }
}
private final class Wave: NSView {
  static let mint = NSColor(red: 0.58, green: 0.95, blue: 0.82, alpha: 1)
  var values = Array(repeating: 0.0, count: 28)
  func add(_ level: Double) {
    values.removeFirst()
    values.append(level)
    needsDisplay = true
  }
  func reset() {
    values = Array(repeating: 0, count: 28)
    needsDisplay = true
  }
  override func draw(_ dirtyRect: NSRect) {
    Self.mint.setFill()
    for (index, value) in values.enumerated() {
      let h = 3 + min(value, 1) * 20
      NSBezierPath(
        roundedRect: .init(x: Double(index * 5), y: 12 - h / 2, width: 3, height: h), xRadius: 1.5,
        yRadius: 1.5
      ).fill()
    }
  }
}
