import Cocoa

@main struct SpokenAudio {
  static func main() throws {
    signal(SIGPIPE, SIG_IGN)
    let args = CommandLine.arguments
    let data = FileHandle.standardInput.readDataToEndOfFile()
    let pcm = data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    precondition(pcm.count > 16000 && pcm.count < 14 * 16000)
    var prefs = Preferences()
    prefs.mode = "Professional"
    let worker = try Recognizer(
      model: URL(fileURLWithPath: args[1]), language: prefs.locale, hints: prefs.hints,
      executable: URL(fileURLWithPath: args[2]))
    let stream = Stream(worker)
    stream.format = Writing(prefs).compose
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let hud = HUD()
    var i = 0
    var total = ""
    var releaseTime: Date?
    var writes = 0
    var target: Insertion?
    if args.count > 3 {
      guard let front = NSWorkspace.shared.frontmostApplication,
        String(front.processIdentifier) == args[3]
      else {
        print("Editor not frontmost")
        exit(1)
      }
      target = try Insertion(forceChat: args.last?.hasPrefix("chat") == true) {
        print($0)
        exit(1)
      }
      hud.show("Fixture", "Microphone off", active: true)
    }
    stream.preview = { if target != nil { hud.text($0) } }
    stream.insert = {
      total += $0
      precondition(releaseTime != nil && writes == 0)
      writes += 1
      print("Release to formatted text (ms):", Int(-releaseTime!.timeIntervalSinceNow * 1000))
      target?.add($0)
    }
    stream.finish = { reason in
      if let reason {
        print(reason)
        exit(1)
      }
      func done() {
        print("Release to verified paste (ms):", Int(-releaseTime!.timeIntervalSinceNow * 1000))
        precondition(writes == 1)
        stream.cancel()
        hud.close()
        if args.last == "chatCount" {
          let exact = total == "1\n2\n3"
          print("Exact three-row count:", exact)
          exit(exact ? 0 : 1)
        }
        let ok =
          (args.last == "chatThree"
            ? total.hasPrefix("1. ") && total.contains("\n3. ") : total.contains("\n1. "))
          && total.contains("\n2. ")
          && total.split(separator: "\n").count == (args.last == "chatOrder" ? 4 : 3)
        print(
          "List recognized:", ok, "insertions:", writes, "lines:",
          total.split(separator: "\n").count)
        exit(ok ? 0 : 1)
      }
      if let target { target.flush(done) } else { done() }
    }
    func next() {
      if i >= pcm.count {
        releaseTime = Date()
        stream.release()
        return
      }
      let end = min(i + 1600, pcm.count)
      let part = Array(pcm[i..<end])
      if target != nil {
        hud.level(
          min(1, Double(sqrt(part.reduce(Float.zero) { $0 + $1 * $1 } / Float(part.count))) * 8))
      }
      stream.append(part)
      i = end
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { next() }
    }
    next()
    RunLoop.main.run()
  }
}
