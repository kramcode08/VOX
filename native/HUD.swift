import Cocoa

/// Normalize against the usable part of a display so resolution and Dock
/// changes cannot leave the drag target outside the visible desktop.
struct BarPlacement: Codable {
  let display: UInt32
  let x, y: CGFloat
  static func clamped(_ origin: NSPoint, size: NSSize, within area: NSRect) -> NSPoint {
    NSPoint(
      x: max(area.minX, min(origin.x, area.maxX - size.width)),
      y: max(area.minY, min(origin.y, area.maxY - size.height)))
  }
  init(display: UInt32, frame: NSRect, area: NSRect) {
    self.display = display
    let pos = Self.clamped(frame.origin, size: frame.size, within: area)
    x = (pos.x - area.minX) / max(1, area.width - frame.width)
    y = (pos.y - area.minY) / max(1, area.height - frame.height)
  }
  func origin(size: NSSize, area: NSRect) -> NSPoint {
    Self.clamped(
      .init(
        x: area.minX + x * (area.width - size.width), y: area.minY + y * (area.height - size.height)
      ), size: size, within: area)
  }
}

private final class PassivePanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  init(size: NSSize) {
    super.init(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    level = .floating
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    hidesOnDeactivate = false
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    isExcludedFromWindowsMenu = true
    isRestorable = false
    isMovable = false
    becomesKeyOnlyIfNeeded = true
  }
}

final class HUD {
  static let barSize = NSSize(width: 104, height: 28)
  private static let positionKey = "BarPlacement.v1"
  private let panel = PassivePanel(size: barSize)
  private let bar = BarView(frame: NSRect(origin: .zero, size: barSize))
  private let bubble = PassivePanel(size: NSSize(width: 316, height: 64))
  private let caption = NSTextField(wrappingLabelWithString: "")
  private let defaults: UserDefaults
  private var revision = 0
  private var wantsCaption = false
  private var hovered = false
  private(set) var positioning = false
  private var placement: BarPlacement? {
    get {
      guard let data = defaults.data(forKey: Self.positionKey) else { return nil }
      return try? JSONDecoder().decode(BarPlacement.self, from: data)
    }
    set {
      if let value = newValue, let data = try? JSONEncoder().encode(value) {
        defaults.set(data, forKey: Self.positionKey)
      } else {
        defaults.removeObject(forKey: Self.positionKey)
      }
    }
  }
  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    panel.contentView = bar
    bar.move = { [weak self] pos, save in self?.move(to: pos, save: save) }
    bar.hover = { [weak self] over in
      self?.hovered = over
      self?.refreshCaption()
    }
    bubble.ignoresMouseEvents = true
    let box = NSView(frame: bubble.contentView!.bounds)
    box.wantsLayer = true
    box.layer?.cornerRadius = 14
    box.layer?.backgroundColor = NSColor(calibratedWhite: 0.08, alpha: 0.96).cgColor
    box.layer?.borderWidth = 1
    box.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
    caption.frame = NSRect(x: 12, y: 6, width: 292, height: 51)
    caption.font = .systemFont(ofSize: 13, weight: .medium)
    caption.textColor = .white
    caption.maximumNumberOfLines = 3
    caption.lineBreakMode = .byWordWrapping
    caption.isSelectable = false
    box.addSubview(caption)
    bubble.contentView = box
    NotificationCenter.default.addObserver(
      self, selector: #selector(screensChanged),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
  }
  private func identifier(_ screen: NSScreen) -> UInt32 {
    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
      ?? 0
  }
  private var pointerScreen: NSScreen? {
    NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
  }
  private func restorePosition() {
    let saved = placement
    let screen = NSScreen.screens.first { identifier($0) == saved?.display } ?? pointerScreen
    guard let bounds = screen?.visibleFrame else { return }
    let standard = NSPoint(x: bounds.midX - Self.barSize.width / 2, y: bounds.minY + 24)
    panel.setFrameOrigin(saved?.origin(size: Self.barSize, area: bounds) ?? standard)
  }
  @objc private func screensChanged() {
    if panel.isVisible {
      restorePosition()
      refreshCaption()
    }
  }
  private func move(to origin: NSPoint, save: Bool) {
    guard let screen = pointerScreen, panel.isVisible else { return }
    let area = screen.visibleFrame
    panel.setFrameOrigin(BarPlacement.clamped(origin, size: Self.barSize, within: area))
    if save {
      placement = BarPlacement(display: identifier(screen), frame: panel.frame, area: area)
    }
    refreshCaption()
  }
  func resetPosition() {
    placement = nil
    screensChanged()
  }
  func togglePositioning() {
    if positioning {
      close()
      return
    }
    close()
    positioning = true
    bar.state = .move
    present()
  }
  private func present() {
    revision += 1
    if !panel.isVisible {
      restorePosition()
      panel.alphaValue = 0
      panel.orderFrontRegardless()
      NSAnimationContext.runAnimationGroup { c in
        c.duration = 0.12
        panel.animator().alphaValue = 1
      }
    }
    refreshCaption()
  }
  private func refreshCaption() {
    guard panel.isVisible, !bar.dragging,
      wantsCaption || (hovered && bar.state == .listening),
      !caption.stringValue.isEmpty,
      let area = panel.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
    else {
      bubble.orderOut(nil)
      return
    }
    let size = bubble.frame.size
    let y =
      panel.frame.maxY + 8 + size.height < area.maxY
      ? panel.frame.maxY + 8 : panel.frame.minY - size.height - 8
    let origin = NSPoint(x: panel.frame.midX - size.width / 2, y: y)
    bubble.setFrameOrigin(BarPlacement.clamped(origin, size: size, within: area))
    bubble.orderFrontRegardless()
  }
  func show(_ title: String, _ line: String = "", active: Bool = false, expanded: Bool = false) {
    positioning = false
    bar.state = active ? .listening : .waiting
    bar.setAccessibilityLabel("VOX " + title)
    wantsCaption = expanded
    caption.stringValue = line
    present()
  }
  func level(_ value: Double) { bar.add(value) }
  func text(_ value: String) {
    caption.stringValue = String(value.suffix(110))
    refreshCaption()
  }
  func close() {
    revision += 1
    positioning = false
    wantsCaption = false
    hovered = false
    caption.stringValue = ""
    bubble.orderOut(nil)
    panel.orderOut(nil)
    bar.reset()
  }
  func notice(_ message: String, success: Bool = false) {
    close()
    bar.state = success ? .done : .issue
    bar.setAccessibilityLabel(success ? "Dictation finished" : "Check VOX")
    if !success {
      caption.stringValue = message
      wantsCaption = true
    }
    present()
    let id = revision
    DispatchQueue.main.asyncAfter(deadline: .now() + (success ? 0.45 : 4.5)) {
      if self.revision == id { self.close() }
    }
  }
}

private final class BarView: NSView {
  enum State { case waiting, listening, move, done, issue }
  var state: State = .waiting { didSet { needsDisplay = true } }
  var hover: ((Bool) -> Void)?
  var move: ((NSPoint, Bool) -> Void)?
  private var grab: NSPoint?
  private(set) var dragging = false
  private var tracker: NSTrackingArea?
  private var values = Array(repeating: 0.0, count: 15)
  private let mint = NSColor(red: 0.55, green: 0.96, blue: 0.81, alpha: 1)
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override var acceptsFirstResponder: Bool { false }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let tracker { removeTrackingArea(tracker) }
    let area = NSTrackingArea(
      rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self,
      userInfo: nil)
    addTrackingArea(area)
    tracker = area
  }
  override func mouseEntered(with event: NSEvent) { hover?(true) }
  override func mouseExited(with event: NSEvent) { hover?(false) }
  override func mouseDown(with event: NSEvent) { grab = event.locationInWindow }
  private func updateDrag(_ event: NSEvent, save: Bool) {
    guard let grab else { return }
    guard let pointer = window?.convertPoint(toScreen: event.locationInWindow) else { return }
    move?(.init(x: pointer.x - grab.x, y: pointer.y - grab.y), save)
  }
  override func mouseDragged(with event: NSEvent) {
    dragging = true
    updateDrag(event, save: false)
  }
  override func mouseUp(with event: NSEvent) {
    if dragging {
      dragging = false
      updateDrag(event, save: true)
    }
    grab = nil
  }
  func reset() {
    values = Array(repeating: 0, count: 15)
    grab = nil
    dragging = false
  }
  func add(_ value: Double) {
    values.removeFirst()
    values.append(max(0, min(value, 1)))
    needsDisplay = true
  }
  override func draw(_ dirtyRect: NSRect) {
    let outline = NSBezierPath(
      roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 14, yRadius: 14)
    NSColor(calibratedWhite: 0.075, alpha: 0.97).setFill()
    outline.fill()
    NSColor.white.withAlphaComponent(0.21).setStroke()
    outline.stroke()
    if state == .listening {
      NSColor.systemOrange.setFill()
      NSBezierPath(ovalIn: NSRect(x: 10, y: 10.5, width: 7, height: 7)).fill()
      mint.setFill()
      for (i, value) in values.enumerated() {
        let h = 3 + value * 14
        NSBezierPath(
          roundedRect: NSRect(x: 24 + CGFloat(i) * 4, y: 14 - h / 2, width: 2.5, height: h),
          xRadius: 1.25, yRadius: 1.25
        ).fill()
      }
    } else {
      let text =
        state == .move
        ? "Move bar" : state == .done ? "✓  Done" : state == .issue ? "Check VOX" : "Working…"
      let style: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
        .foregroundColor: state == .issue ? NSColor.systemOrange : mint,
      ]
      let size = text.size(withAttributes: style)
      text.draw(at: NSPoint(x: 46 - size.width / 2, y: 14 - size.height / 2), withAttributes: style)
    }
    NSColor.white.withAlphaComponent(0.52).setFill()
    for x in [89, 93] {
      for y in [9, 13, 17] { NSBezierPath(ovalIn: NSRect(x: x, y: y, width: 2, height: 2)).fill() }
    }
  }
}
