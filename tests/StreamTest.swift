import Foundation

@main struct StreamTest {
  static func main() throws {
    signal(SIGPIPE, SIG_IGN)
    var a = Utterance()
    a.append("We write some more words", rolling: true)
    a.append("more words today", rolling: false)
    precondition(a.text == "We write some more words today")
    a.append("today", rolling: false)
    precondition(a.text.hasSuffix("today today"))
    let raw = try Data(contentsOf: URL(fileURLWithPath: ".build/whisper.cpp-1.9.5/samples/jfk.wav"))
    let pcm = raw.suffix(from: raw.range(of: Data("data".utf8))!.upperBound + 4).withUnsafeBytes {
      $0.bindMemory(to: Int16.self).map { Float($0) / 32768 }
    }
    let worker = try Recognizer(
      model: URL(fileURLWithPath: CommandLine.arguments[1]), language: "en", hints: "",
      executable: URL(fileURLWithPath: ".build/vox-asr"))
    let stream = Stream(worker)
    var total = ""
    var previews = 0
    var inserts = 0
    var releaseTime: Date?
    stream.preview = { if !$0.isEmpty && releaseTime == nil { previews += 1 } }
    var i = 0
    stream.insert = { part in
      precondition(releaseTime != nil)
      inserts += 1
      total += part
      print("Release to text (ms)", Int(-releaseTime!.timeIntervalSinceNow * 1000))
    }
    var done = false
    stream.finish = { err in
      stream.cancel()
      let text = total.lowercased()
      print(
        "Final words", text.split(separator: " ").count, "previews", previews, "insertions", inserts
      )
      precondition(
        previews > 0 && inserts == 1 && err == nil && text.contains("country can do for you")
          && text.contains("you can do for your country")
          && text.components(separatedBy: "country").count == 3)
      done = true
    }
    func feed() {
      if i >= pcm.count {
        releaseTime = Date()
        stream.release()
        return
      }
      let end = min(i + 1600, pcm.count)
      stream.append(Array(pcm[i..<end]))
      i = end
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { feed() }
    }
    feed()
    while !done { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
  }
}
