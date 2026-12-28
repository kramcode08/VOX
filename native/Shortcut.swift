import Cocoa

struct Binding {
    static let letters: [String: Int64] = [
        "A":0,"S":1,"D":2,"F":3,"H":4,"G":5,"Z":6,"X":7,"C":8,"V":9,"B":11,
        "Q":12,"W":13,"E":14,"R":15,"Y":16,"T":17,"O":31,"U":32,"I":34,"P":35,
        "L":37,"J":38,"K":40,"N":45,"M":46,"Space":49
    ]
    static let mods: [String: CGEventFlags] = ["⌃⌥":[.maskControl,.maskAlternate],"⌃⇧":[.maskControl,.maskShift],"⌘⇧":[.maskCommand,.maskShift],"⌃⌘":[.maskControl,.maskCommand]]
    let id: String
    var code: Int64 {
        switch id {
        case "Fn": return 63
        case "Right Option": return 61
        case "Right Command": return 54
        case "Escape": return 53
        default: return Self.letters[String(id.dropFirst(2))] ?? -1
        }
    }
    var flag: UInt64? {
        switch id {
        case "Fn": return CGEventFlags.maskSecondaryFn.rawValue
        case "Right Option": return 0x40
        case "Right Command": return 0x10
        default: return nil
        }
    }
    func transition(type: CGEventType, key: Int64, flags: CGEventFlags) -> Bool? {
        guard code == key else { return nil }
        if let flag { return type == .flagsChanged ? (flag & flags.rawValue != 0) : nil }
        if type == .keyUp { return false }
        let held = flags.intersection([.maskCommand,.maskShift,.maskAlternate,.maskControl])
        return type == .keyDown && (id == "Escape" || held == Self.mods[String(id.prefix(2))]) ? true : nil
    }
}

final class Shortcut {
    enum Action { case down, up, cancel, lost, typing }
    var primary = "Fn", alternate = "Right Option", cancel = "Escape"
    var callback: (Action,String)->Void = { _,_ in }
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private var held: String?
    var active: Bool { port.map { CGEvent.tapIsEnabled(tap:$0) } ?? false }
    static let marker: Int64 = 0x564F5854595045
    func install() {
        if active { return }
        if let port { CFMachPortInvalidate(port) }
        guard CGPreflightListenEventAccess() || AXIsProcessTrusted() else { return }
        let mask = [CGEventType.flagsChanged,.keyDown,.keyUp,.leftMouseDown,.rightMouseDown].reduce(UInt64(0)) { $0 | (1 << $1.rawValue) }
        port = CGEvent.tapCreate(tap:.cgSessionEventTap,place:.headInsertEventTap,options:.listenOnly,eventsOfInterest:mask,callback:{ _,type,event,info in
            if let info, event.getIntegerValueField(.eventSourceUserData) != Shortcut.marker {
                let listener = Unmanaged<Shortcut>.fromOpaque(info).takeUnretainedValue()
                let key = event.getIntegerValueField(.keyboardEventKeycode)
                let flags = event.flags
                if type != .keyDown || event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    listener.process(type,key,flags)
                }
            }
            return Unmanaged.passUnretained(event)
        },userInfo: Unmanaged.passUnretained(self).toOpaque())
        if let port {
            source = CFMachPortCreateRunLoopSource(nil,port,0)
            CFRunLoopAddSource(CFRunLoopGetMain(),source,.commonModes)
            CGEvent.tapEnable(tap:port,enable:true)
        }
    }
    func process(_ type:CGEventType, _ key:Int64, _ flags:CGEventFlags) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            held = nil
            callback(.lost,"")
            if let port { CGEvent.tapEnable(tap:port,enable:true) }
            return
        }
        if Binding(id:cancel).transition(type:type,key:key,flags:flags) == true {
            callback(.cancel,cancel); return
        }
        if let id = held, Binding(id:id).transition(type:type,key:key,flags:flags) == false {
            held = nil; callback(.up,id); return
        }
        for id in [primary,alternate] where id != "Off" {
            if Binding(id:id).transition(type:type,key:key,flags:flags) == true {
                if held == nil { held = id; callback(.down,id) }
                return
            }
        }
        if type == .keyDown || type == .leftMouseDown || type == .rightMouseDown { callback(.typing,"") }
    }
    func checkRelease() {
        guard let id = held else { return }
        let binding = Binding(id:id)
        let pressed = binding.flag.map { CGEventSource.flagsState(.combinedSessionState).rawValue & $0 != 0 }
            ?? CGEventSource.keyState(.combinedSessionState,key:CGKeyCode(binding.code))
        if !pressed { held = nil; callback(.up,id) }
    }
}

final class MenuBar: NSObject, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    var update: () -> Void = {}
    var select: (String)->Void = {_ in}
    override init() {
        super.init()
        item.menu = NSMenu()
        item.menu?.delegate = self
        icon(false)
    }
    func icon(_ recording:Bool) {
        item.button?.image = NSImage(systemSymbolName:recording ? "mic.fill" : "waveform", accessibilityDescription:recording ? "VOX microphone active" : "VOX")
        item.button?.contentTintColor = recording ? .systemOrange : nil
        item.button?.title = recording ? " VOX" : ""
    }
    func menuNeedsUpdate(_ menu:NSMenu) { update() }
    func populate(_ rows:[(String,String)]) {
        guard let menu = item.menu else { return }
        menu.removeAllItems()
        for (title,id) in rows {
            if title.isEmpty { menu.addItem(.separator()); continue }
            let row = NSMenuItem(title:title,action:id.isEmpty ? nil : #selector(clicked(_:)),keyEquivalent:id == "quit" ? "q" : "")
            row.target = self
            row.representedObject = id
            menu.addItem(row)
        }
    }
    @objc func clicked(_ item:NSMenuItem) {
        if let id = item.representedObject as? String { DispatchQueue.main.async { self.select(id) } }
    }
}
