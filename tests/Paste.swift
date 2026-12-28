import Cocoa

@main struct PasteTests {
  static func main() {
    // All synthetic clipboard cases use a private board. Never inspect user data.
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    board.clearContents()
    guard let empty = TemporaryPaste("First line\nSecond line", on: board) else {
      fatalError("Empty board failed")
    }
    precondition(board.string(forType: .string) == "First line\nSecond line")
    precondition(empty.restore() && board.string(forType: .string) == nil)
    let rich = NSPasteboardItem()
    let blob = Data([0, 212, 255, 0])
    let type = NSPasteboard.PasteboardType("test.vox.arbitrary")
    rich.setString("existing text", forType: .string)
    rich.setData(blob, forType: type)
    let second = NSPasteboardItem()
    second.setString("another item", forType: .string)
    precondition(board.writeObjects([rich, second]))
    guard let first = TemporaryPaste("First line\nSecond line", on: board) else {
      fatalError("Snapshot failed")
    }
    precondition(board.string(forType: .string) == "First line\nSecond line")
    precondition(board.pasteboardItems?.count == 1)
    precondition(board.types?.contains(.init("org.nspasteboard.ConcealedType")) == true)
    precondition(first.restore())
    let restored = board.pasteboardItems!
    precondition(restored.count == 2)
    precondition(restored[0].string(forType: .string) == "existing text")
    precondition(restored[0].data(forType: type) == blob)
    precondition(restored[1].string(forType: .string) == "another item")
    guard let changed = TemporaryPaste("First line\nSecond line", on: board) else {
      fatalError("Second snapshot failed")
    }
    board.clearContents()
    board.setString("newer", forType: .string)
    precondition(changed.restore() && board.string(forType: .string) == "newer")
    board.clearContents()
    board.setData(Data(), forType: .init("org.nspasteboard.ConcealedType"))
    let count = board.changeCount
    precondition(
      TemporaryPaste("First line\nSecond line", on: board) == nil && board.changeCount == count)
    print(
      "One temporary paste, empty, multiple items, rich data, ownership and protected items passed")
  }
}
