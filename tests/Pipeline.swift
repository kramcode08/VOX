import Cocoa

// Real, public audio into the isolated worker and then a disposable external app.
@main struct Pipeline {
  static func main() throws {
    signal(SIGPIPE, SIG_IGN)
    let args = CommandLine.arguments
    let source = try Data(
      contentsOf: URL(fileURLWithPath: ".build/whisper.cpp-1.9.5/samples/jfk.wav"))
    let pcm = source.suffix(from: source.range(of: Data("data".utf8))!.upperBound + 4)
      .withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float($0) / 32768 } }
    let worker = try Recognizer(
      model: URL(fileURLWithPath: args[1]), language: "en", hints: "",
      executable: URL(fileURLWithPath: args[2]))
    let stream = Stream(worker)
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    guard let front = NSWorkspace.shared.frontmostApplication,
      String(front.processIdentifier) == args[3]
    else {
      print("Editor not focused")
      exit(1)
    }
    let insert = try Insertion {
      print($0)
      exit(1)
    }
    let hud = HUD()
    hud.show("Public audio test", "Microphone off", active: true)
    stream.preview = { text in hud.text(text) }
    var n = 0
    var releaseTime: Date?
    var writes = 0
    stream.insert = { delta in
      precondition(releaseTime != nil && writes == 0)
      writes += 1
      insert.add(delta)
    }
    stream.finish = { reason in
      if let reason {
        print(reason)
        exit(1)
      }
      insert.flush {
        let focus =
          NSWorkspace.shared.frontmostApplication?.processIdentifier == front.processIdentifier
        hud.close()
        stream.cancel()
        print(
          "Release to verified paste (ms):", Int(-releaseTime!.timeIntervalSinceNow * 1000),
          "Focus preserved:", focus)
        exit(focus && writes == 1 ? 0 : 1)
      }
    }
    func next() {
      if n >= pcm.count {
        releaseTime = Date()
        stream.release()
        return
      }
      let end = min(n + 1600, pcm.count)
      let part = Array(pcm[n..<end])
      stream.append(part)
      hud.level(
        min(1, Double(sqrt(part.reduce(Float.zero) { $0 + $1 * $1 } / Float(part.count))) * 6))
      n = end
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { next() }
    }
    next()
    RunLoop.main.run()
  }
}
