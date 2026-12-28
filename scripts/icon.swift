import AppKit

let n = NSImage(size: NSSize(width: 1024, height: 1024))
n.lockFocus()
NSBezierPath(roundedRect: NSRect(x: 60, y: 60, width: 904, height: 904), xRadius: 208, yRadius: 208)
  .addClip()
NSGradient(
  starting: NSColor(red: 0.19, green: 0.21, blue: 0.23, alpha: 1),
  ending: NSColor(red: 0.045, green: 0.05, blue: 0.06, alpha: 1))!.draw(
    in: NSRect(x: 0, y: 0, width: 1024, height: 1024), angle: -70)
for (i, h) in [172, 326, 486, 326, 172].enumerated() {
  NSColor(red: 0.48 + Double(i) * 0.071, green: 0.96, blue: 0.78 + Double(i) * 0.044, alpha: 1)
    .setFill()
  let r = NSRect(x: 225 + 122 * i, y: 512 - h / 2, width: 86, height: h)
  NSBezierPath(roundedRect: r, xRadius: 43, yRadius: 43).fill()
}
n.unlockFocus()
try! NSBitmapImageRep(data: n.tiffRepresentation!)!.representation(using: .png, properties: [:])!
  .write(to: URL(fileURLWithPath: ".build/icon.png"))
