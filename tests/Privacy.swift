import Foundation

@main struct Privacy {
  static func main() throws {
    signal(SIGPIPE, SIG_IGN)
    // An idle Capture exercises the shutdown barrier without opening the mic.
    let capture = Capture(
      receive: { _ in fatalError("Unexpected audio") },
      failed: { _ in fatalError("Capture error") })
    var drained = 0
    DispatchQueue.main.async { drained = 1 }
    capture.stop {
      precondition(Thread.isMainThread && drained == 1)
      drained += 1
    }
    let deadline = Date().addingTimeInterval(1)
    while drained < 2 && Date() < deadline {
      RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    }
    precondition(drained == 2)
    print("Capture shutdown barrier ran after pending main-queue work")
    let invalid = URL(fileURLWithPath: "/dev/null")
    let exe = URL(fileURLWithPath: ".build/vox-asr")
    assert(!Model.all[0].valid(invalid))
    let silent = Stream(try Recognizer(model: invalid, language: "en", hints: "", executable: exe))
    var outcome = ""
    silent.finish = { outcome = $0 ?? "" }
    silent.insert = { _ in fatalError("Unexpected write") }
    for _ in 0..<1000 { silent.append([Float](repeating: 0, count: 1600)) }
    silent.release()
    assert(outcome == "No speech detected.")
    silent.cancel()
    let broken = Stream(try Recognizer(model: invalid, language: "en", hints: "", executable: exe))
    broken.finish = { outcome = $0 ?? "" }
    broken.append([Float](repeating: 0.1, count: 16000))
    RunLoop.main.run(until: Date().addingTimeInterval(0.7))
    assert(outcome.contains("decoder stopped"))
    broken.cancel()
    let stream = Stream(
      try Recognizer(
        model: URL(fileURLWithPath: CommandLine.arguments[1]), language: "en", hints: "",
        executable: exe))
    stream.finish = { _ in fatalError("Late result") }
    stream.insert = { _ in fatalError("Late write") }
    stream.append([Float](repeating: 0.1, count: 16000))
    stream.cancel()
    RunLoop.main.run(until: Date().addingTimeInterval(1))
    print("Silence, corrupt model, worker failure and cancellation passed")
  }
}
