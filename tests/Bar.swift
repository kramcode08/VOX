import Cocoa

@main struct BarTest {
  static func main() throws {
    let size = HUD.barSize
    let left = NSRect(x: -1920, y: -140, width: 1920, height: 1040)
    let screen = NSRect(x: 0, y: 35, width: 1440, height: 830)
    let origin = NSPoint(x: -1130, y: 549)
    let position = BarPlacement(display: 17, frame: NSRect(origin: origin, size: size), area: left)
    let saved = try JSONDecoder().decode(BarPlacement.self, from: JSONEncoder().encode(position))
    assert(saved.display == 17)
    assert(abs(saved.origin(size: size, area: left).x - origin.x) < 0.01)
    assert(abs(saved.origin(size: size, area: left).y - origin.y) < 0.01)
    assert(screen.contains(NSRect(origin: saved.origin(size: size, area: screen), size: size)))
    let edge = BarPlacement.clamped(.init(x: 5000, y: -1000), size: size, within: screen)
    assert(edge.x == screen.maxX - size.width && edge.y == screen.minY)
    assert(size.width <= 110 && size.height <= 30)
    print("Compact bar dimensions, display, restoration and offscreen clamping passed.")
  }
}
