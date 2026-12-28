import Carbon.HIToolbox
import Cocoa

private func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
  var result: CFTypeRef?
  return AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success ? result : nil
}
private func focused(_ app: AXUIElement) -> AXUIElement? {
  guard let obj = attribute(app, kAXFocusedUIElementAttribute),
    CFGetTypeID(obj) == AXUIElementGetTypeID()
  else { return nil }
  return (obj as! AXUIElement)
}
private func selection(_ element: AXUIElement) -> CFRange? {
  guard let obj = attribute(element, kAXSelectedTextRangeAttribute),
    CFGetTypeID(obj) == AXValueGetTypeID()
  else { return nil }
  var range = CFRange()
  guard AXValueGetValue(obj as! AXValue, .cfRange, &range) else { return nil }
  return range
}

final class Insertion {
  // Rich-text composers can report AXSelectedText as writable and silently ignore edits.
  static func usesTyping(_ bundle: String?) -> Bool {
    bundle == "com.openai.codex" || bundle == "com.openai.chat"
  }
  private let typing: Bool
  private let pid: pid_t
  private let app, element: AXUIElement
  private var caret: Int
  private var queue = [String]()
  private var writing = false, cancelled = false
  private var complete: (() -> Void)?
  private let failure: (String) -> Void

  init(forceTyping: Bool = false, failure: @escaping (String) -> Void) throws {
    self.failure = failure
    guard AXIsProcessTrusted() else {
      throw VoxError.problem("Enable VOX in Privacy & Security → Accessibility.")
    }
    guard let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != getpid()
    else {
      throw VoxError.problem("Place the cursor in another app first.")
    }
    typing = forceTyping || Self.usesTyping(front.bundleIdentifier)
    pid = front.processIdentifier
    app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 0.2)
    var candidate = focused(app)
    if typing && candidate == nil {
      // A cold web accessibility tree can return no element on its first query.
      // Only retry discovery. Never retry an edit.
      Thread.sleep(forTimeInterval: 0.06)
      candidate = focused(app)
    }
    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
      let field = candidate, !IsSecureEventInputEnabled(),
      attribute(field, kAXSubroleAttribute) as? String != "AXSecureTextField",
      let range = selection(field), range.location >= 0
    else {
      throw VoxError.problem("No accessible caret. Try a standard text field or TextEdit.")
    }
    guard range.length == 0 else {
      throw VoxError.problem("Deselect the text first. VOX won’t overwrite it.")
    }
    element = field
    caret = range.location
    AXUIElementSetMessagingTimeout(field, 0.2)
  }
  private func unchanged() -> Bool {
    guard AXIsProcessTrusted(), NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
      let current = focused(app), CFEqual(current, element), !IsSecureEventInputEnabled(),
      attribute(element, kAXSubroleAttribute) as? String != "AXSecureTextField"
    else { return false }
    return true
  }
  func valid() -> Bool {
    guard unchanged() else { return false }
    return writing || (selection(element).map { $0.location == caret && $0.length == 0 } ?? false)
  }
  func add(_ text: String) {
    guard !cancelled else { return }
    var piece = ""
    // A Return event could send the draft. Keep a Unicode line separator with
    // the next list digit because some editors omit a trailing break from AX offsets.
    let input = typing ? text.replacingOccurrences(of: "\n", with: "\u{2028}") : text
    for char in input {
      if !piece.isEmpty
        && ((typing && piece != "\u{2028}") || piece.utf16.count + String(char).utf16.count > 20)
      {
        queue.append(piece)
        piece = ""
      }
      piece.append(char)
    }
    if !piece.isEmpty { queue.append(piece) }
    pump()
  }
  func flush(_ done: @escaping () -> Void) {
    complete = done
    pump()
  }
  func cancel() {
    cancelled = true
    queue.removeAll()
    complete = nil
  }
  private func pump() {
    guard !cancelled, !writing else { return }
    if queue.isEmpty {
      let done = complete
      complete = nil
      done?()
      return
    }
    guard valid() else {
      failure("Cursor or focus changed. Dictation stopped.")
      return
    }
    let piece = queue.removeFirst()
    writing = true
    var canSet = DarwinBoolean(false)
    if !typing {
      AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &canSet)
    }
    if canSet.boolValue {
      guard
        AXUIElementSetAttributeValue(
          element, kAXSelectedTextAttribute as CFString, piece as CFString) == .success
      else {
        failure("This field refused the edit. Try TextEdit.")
        return
      }
    } else {
      guard CGPreflightPostEventAccess(), piece.utf16.count <= 20,
        let source = CGEventSource(stateID: .privateState),
        let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
        let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)
      else {
        failure("Keyboard insertion unavailable. Check Accessibility.")
        return
      }
      let utf = Array(piece.utf16)
      for event in [down, up] {
        event.flags = []
        event.setIntegerValueField(.eventSourceUserData, value: Shortcut.marker)
        event.keyboardSetUnicodeString(stringLength: utf.count, unicodeString: utf)
        event.postToPid(pid)
      }
    }
    if typing {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.005) { self.verify(piece, attempt: 0) }
    } else {
      verify(piece, attempt: 0)
    }
  }
  private static func equivalent(_ actual: String, _ typed: String) -> Bool {
    // Web editors may expose a trailing space as NBSP or render smart quotes.
    func normalize(_ s: String) -> String {
      s.replacingOccurrences(of: "\u{a0}", with: " ")
        .replacingOccurrences(of: "\u{2028}", with: "\n")
        .replacingOccurrences(of: "’", with: "'")
        .replacingOccurrences(of: "‘", with: "'")
        .replacingOccurrences(of: "“", with: "\"")
        .replacingOccurrences(of: "”", with: "\"")
    }
    return normalize(actual) == normalize(typed)
  }
  private func verify(_ piece: String, attempt: Int) {
    guard !cancelled else { return }
    guard unchanged() else {
      failure("Focus lost. Check the last words.")
      return
    }
    let end = caret + piece.utf16.count
    let current = selection(element)
    if let range = current, range.length == 0, range.location == end {
      var r = CFRange(location: caret, length: piece.utf16.count)
      var actual: CFTypeRef?
      if let value = AXValueCreate(.cfRange, &r),
        AXUIElementCopyParameterizedAttributeValue(
          element, kAXStringForRangeParameterizedAttribute as CFString, value, &actual) == .success,
        let readback = actual as? String, readback != piece,
        !typing || !Self.equivalent(readback, piece)
      {
        failure("Editor modified the last words. Stopped to avoid duplication.")
        return
      }
      caret = end
      writing = false
      DispatchQueue.main.async { self.pump() }
    } else if attempt < 32 {
      DispatchQueue.main.asyncAfter(deadline: .now() + (attempt < 4 ? 0.01 : 0.04)) {
        self.verify(piece, attempt: attempt + 1)
      }
    } else {
      if let range = current, range.location == caret, range.length == 0 {
        failure("The cursor didn’t advance. Check the last word before continuing.")
      } else {
        failure("Couldn’t confirm the last edit. Stopped to avoid repeating text.")
      }
    }
  }
}
