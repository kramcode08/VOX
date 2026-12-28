import Cocoa
import Carbon.HIToolbox

private func attribute(_ element:AXUIElement,_ key:String) -> CFTypeRef? {
    var result: CFTypeRef?
    return AXUIElementCopyAttributeValue(element,key as CFString,&result) == .success ? result : nil
}
private func focused(_ app:AXUIElement) -> AXUIElement? {
    guard let obj = attribute(app,kAXFocusedUIElementAttribute), CFGetTypeID(obj) == AXUIElementGetTypeID() else { return nil }
    return (obj as! AXUIElement)
}
private func selection(_ element: AXUIElement) -> CFRange? {
    guard let obj = attribute(element,kAXSelectedTextRangeAttribute), CFGetTypeID(obj) == AXValueGetTypeID() else { return nil }
    var range = CFRange()
    guard AXValueGetValue(obj as! AXValue,.cfRange,&range) else { return nil }
    return range
}

final class Insertion {
    private let pid: pid_t
    private let app, element: AXUIElement
    private var caret: Int
    private var queue = [String]()
    private var writing = false, cancelled = false
    private var complete: (() -> Void)?
    private let failure: (String)->Void

    init(failure: @escaping (String)->Void) throws {
        self.failure = failure
        guard AXIsProcessTrusted() else { throw VoxError.problem("Enable VOX in Privacy & Security → Accessibility.") }
        guard let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != getpid() else {
            throw VoxError.problem("Place the cursor in another app first.")
        }
        pid = front.processIdentifier
        app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app,0.2)
        guard let field = focused(app), !IsSecureEventInputEnabled(),
              attribute(field,kAXSubroleAttribute) as? String != "AXSecureTextField",
              let range = selection(field), range.location >= 0 else {
            throw VoxError.problem("No accessible caret. Try a standard text field or TextEdit.")
        }
        guard range.length == 0 else { throw VoxError.problem("Deselect the text first. VOX won’t overwrite it.") }
        element = field
        caret = range.location
        AXUIElementSetMessagingTimeout(field,0.2)
    }
    private func unchanged() -> Bool {
        guard AXIsProcessTrusted(), NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
              let current = focused(app), CFEqual(current,element), !IsSecureEventInputEnabled(),
              attribute(element,kAXSubroleAttribute) as? String != "AXSecureTextField" else { return false }
        return true
    }
    func valid() -> Bool {
        guard unchanged() else { return false }
        return writing || (selection(element).map { $0.location == caret && $0.length == 0 } ?? false)
    }
    func add(_ text:String) {
        guard !cancelled else { return }
        var piece = ""
        for char in text {
            if piece.utf16.count + String(char).utf16.count > 20 && !piece.isEmpty {
                queue.append(piece)
                piece = ""
            }
            piece.append(char)
        }
        if !piece.isEmpty { queue.append(piece) }
        pump()
    }
    func flush(_ done: @escaping ()->Void) { complete = done; pump() }
    func cancel() { cancelled = true; queue.removeAll(); complete = nil }
    private func pump() {
        guard !cancelled, !writing else { return }
        if queue.isEmpty { let done = complete; complete = nil; done?(); return }
        guard valid() else { failure("Cursor or focus changed. Dictation stopped."); return }
        let piece = queue.removeFirst()
        writing = true
        var canSet = DarwinBoolean(false)
        AXUIElementIsAttributeSettable(element,kAXSelectedTextAttribute as CFString,&canSet)
        if canSet.boolValue {
            guard AXUIElementSetAttributeValue(element,kAXSelectedTextAttribute as CFString,piece as CFString) == .success else {
                failure("This field refused the edit. Try TextEdit."); return
            }
        } else {
            guard CGPreflightPostEventAccess(),piece.utf16.count <= 20,
                  let source = CGEventSource(stateID:.privateState),
                  let down = CGEvent(keyboardEventSource:source,virtualKey:0,keyDown:true),
                  let up = CGEvent(keyboardEventSource:source,virtualKey:0,keyDown:false) else {
                failure("Keyboard insertion unavailable. Check Accessibility."); return
            }
            let utf = Array(piece.utf16)
            for event in [down,up] {
                event.flags = []
                event.setIntegerValueField(.eventSourceUserData,value:Shortcut.marker)
                event.keyboardSetUnicodeString(stringLength:utf.count,unicodeString:utf)
                event.postToPid(pid)
            }
        }
        verify(piece,attempt:0)
    }
    private func verify(_ piece:String,attempt:Int) {
        guard !cancelled else { return }
        guard unchanged() else { failure("Focus lost. Check the last words."); return }
        let end = caret + piece.utf16.count
        if let range = selection(element), range.length == 0, range.location == end {
            var r = CFRange(location:caret,length:piece.utf16.count)
            var actual: CFTypeRef?
            if let value = AXValueCreate(.cfRange,&r),
               AXUIElementCopyParameterizedAttributeValue(element,kAXStringForRangeParameterizedAttribute as CFString,value,&actual) == .success,
               let readback = actual as? String, readback != piece {
                failure("Editor modified the last words. Stopped to avoid duplication."); return
            }
            caret = end
            writing = false
            DispatchQueue.main.async { self.pump() }
        } else if attempt < 12 {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.035) { self.verify(piece,attempt:attempt+1) }
        } else { failure("Couldn’t verify insertion. Check the field or try TextEdit.") }
    }
}
