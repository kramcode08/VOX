import Cocoa

@main struct Tests {
  static func main() {
    let s = Shortcut()
    var events = [String]()
    s.callback = { events.append("\($0) \($1)") }
    s.process(.flagsChanged, 63, .maskSecondaryFn)
    s.process(.flagsChanged, 63, .maskSecondaryFn)
    s.process(.flagsChanged, 63, [])
    s.process(.flagsChanged, 61, .init(rawValue: 0x80040))
    s.process(.flagsChanged, 61, [])
    s.primary = "⌃⌥V"
    s.process(.keyDown, 9, [.maskControl, .maskAlternate])
    s.process(.keyUp, 9, [])
    s.process(.keyDown, 53, [])
    assert(
      events == [
        "down Fn", "up Fn", "down Right Option", "up Right Option", "down ⌃⌥V", "up ⌃⌥V",
        "cancel Escape",
      ])
    assert(
      Binding(id: "Fn").transition(type: .flagsChanged, key: 54, flags: .maskSecondaryFn) == nil)
    print("Key transitions passed")
  }
}
