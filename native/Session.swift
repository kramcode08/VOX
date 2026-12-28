import AVFoundation
import Cocoa

// Owns a single use of the microphone. Only the main thread changes state.
final class Session {
  enum Intent { case meter, practice, dictate }
  let intent: Intent, prefs: Preferences, hud: HUD
  var completed: (String?) -> Void = { _ in }
  var captureChanged: (Bool) -> Void = { _ in }
  private var capture: Capture?
  private var target: Insertion?
  private var stream: Stream?
  private var timer: Timer?
  private var lastAudio = Date()
  private var started = Date()
  private var lastPaint = Date.distantPast
  private(set) var ending = false, active = false, level = 0.0
  private var closed = false
  init(intent: Intent, prefs: Preferences, hud: HUD) {
    self.intent = intent
    self.prefs = prefs
    self.hud = hud
  }
  var show: Bool { prefs.hud || intent != .dictate }
  func start() throws {
    if intent == .dictate {
      target = try Insertion { [weak self] in self?.end($0) }
    }
    if intent != .meter {
      let worker = try Recognizer(
        model: prefs.selected.location, language: prefs.locale, hints: prefs.hints)
      let pipe = Stream(worker)
      pipe.format = Writing(prefs).compose
      stream = pipe
      pipe.insert = { [weak self] piece in self?.target?.add(piece) }
      pipe.preview = { [weak self] text in
        if let self, self.show, !text.isEmpty { self.hud.text(text) }
      }
      pipe.finish = { [weak self] error in
        guard let self else { return }
        if let error {
          self.end(error)
        } else if let target = self.target {
          target.flush { [weak self] in self?.end(nil) }
        } else {
          self.end(nil)
        }
      }
    }
    capture = Capture(
      receive: { [weak self] pcm in
        DispatchQueue.main.async { self?.receive(pcm) }
      },
      failed: { [weak self] error in
        DispatchQueue.main.async { self?.end(error) }
      })
    if show { hud.show("Starting…", "Opening microphone") }
    timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
      guard let self else { return }
      if let target = self.target, !target.valid() {
        self.end("Cursor or focus changed. Stopped.")
        return
      }
      if self.ending { return }
      if Date().timeIntervalSince(self.lastAudio) > 4 {
        self.end("No audio input. Check the microphone.")
        return
      }
      let duration = Date().timeIntervalSince(self.started)
      if (self.intent != .dictate && duration > 20) || duration > 600 { self.release() }
    }
    capture?.start(prefs.device)
  }
  private func receive(_ pcm: [Float]) {
    guard !closed else { return }
    if ending {
      stream?.append(pcm)
      return
    }
    lastAudio = Date()
    if !active {
      active = true
      captureChanged(true)
      if show {
        hud.show(
          intent == .meter ? "Mic test" : "Listening",
          intent == .dictate
            ? prefs.language + "  ·  " + prefs.cancel + " to cancel"
            : "Private test • No text inserted", active: true, expanded: intent == .practice)
      }
    }
    if lastAudio.timeIntervalSince(lastPaint) > 0.033 {
      level = min(1, Double(sqrt(pcm.reduce(Float.zero) { $0 + $1 * $1 } / Float(pcm.count))) * 13)
      hud.level(level)
      lastPaint = lastAudio
    }
    stream?.append(pcm)
  }
  private func stopMic(drained: (() -> Void)? = nil) {
    if let capture { capture.stop(drained: drained) } else { drained?() }
    capture = nil
    active = false
    level = 0
    captureChanged(false)
  }
  func release() {
    guard !ending, !closed else { return }
    ending = true
    if stream != nil && show { hud.show("Finishing…", "Processing locally") }
    stopMic { [weak self] in
      guard let self, !self.closed else { return }
      if let stream = self.stream { stream.release() } else { self.end(nil) }
    }
  }
  func end(_ message: String?, cancel: Bool = false) {
    guard !closed else { return }
    closed = true
    timer?.invalidate()
    stopMic()
    target?.cancel()
    target = nil
    stream?.cancel()
    stream = nil
    hud.close()
    if !cancel, message == nil && show {
      hud.notice(intent == .dictate ? "Dictation finished" : "Test finished", success: true)
    }
    completed(message)
  }
}
