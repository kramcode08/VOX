import Cocoa
@main struct Editor {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let window = NSWindow(contentRect:NSRect(x:160,y:180,width:440,height:150),styleMask:[.titled],backing:.buffered,defer:false)
        window.title = "VOX • Disposable insertion test"
        let text = NSView(frame:window.contentView!.bounds)
        let field = NSTextField(frame:NSRect(x:10,y:60,width:410,height:36))
        let view = NSTextView(frame:text.bounds)
        let single = CommandLine.arguments.contains("single")
        let value = "left  right"
        if single { field.stringValue = value; text.addSubview(field) }
        else { view.isRichText = false; view.string = value; text.addSubview(view) }
        window.contentView = text
        window.makeKeyAndOrderFront(nil)
        app.activate(ignoringOtherApps:true)
        window.makeFirstResponder(single ? field : view)
        let range = NSRange(location:5,length:CommandLine.arguments.contains("select") ? 2 : 0)
        if single { field.currentEditor()?.selectedRange = range } else { view.selectedRange = range }
        let pipeline = CommandLine.arguments.contains("pipeline")
        DispatchQueue.main.asyncAfter(deadline:.now()+(pipeline ? 17 : 4)) {
            let final = single ? field.stringValue : view.string
            if pipeline {
                let words = final.lowercased()
                let ok = words.hasPrefix("left ") && words.hasSuffix(" right") && words.contains("country can do for you") && words.contains("you can do for your country") && words.components(separatedBy:"country").count == 3
                print("Received expected phrases and preserved context:",ok)
                exit(ok ? 0 : 1)
            }
            let piece = single ? "voice हिंदी" : "voice हिंदी\nnext"
            let expected = range.length == 0 ? "left "+piece+" right" : value
            print(final == expected ? "editor passed" : "editor failed")
            exit(final == expected ? 0 : 1)
        }
        app.run()
    }
}
