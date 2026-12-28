import Foundation

// Only complete audio windows enter this draft. Preview hypotheses may change
// every word, including the first, without touching the destination.
struct Utterance {
  private(set) var text = ""
  private var overlap = [String]()
  private func key(_ word: String) -> String {
    word.lowercased().trimmingCharacters(in: .punctuationCharacters)
  }
  mutating func append(_ output: String, rolling: Bool) {
    let tokens = output.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    var skip = 0
    for n in stride(from: min(tokens.count, overlap.count), through: 1, by: -1) {
      if overlap.suffix(n).map(key) == tokens.prefix(n).map(key) {
        skip = n
        break
      }
    }
    if skip < tokens.count {
      if !text.isEmpty { text += " " }
      text += tokens.dropFirst(skip).joined(separator: " ")
    }
    overlap = rolling ? Array(tokens.suffix(10)) : []
  }
}

final class Stream {
  let worker: Recognizer
  var insert: (String) -> Void = { _ in }
  var preview: (String) -> Void = { _ in }
  var finish: (String?) -> Void = { _ in }
  var format: (String) -> String = { $0 }
  private var draft = Utterance()
  private var latest: String?
  private var finished = false
  private func deliver() {
    guard released, !finished, !cancelled else { return }
    finished = true
    let result = format(draft.text).trimmingCharacters(in: .whitespacesAndNewlines)
    draft = Utterance()
    latest = nil
    guard !result.isEmpty else {
      finish("No speech detected.")
      return
    }
    preview(String(result.suffix(150)))
    if !cancelled { insert(result) }
    if !cancelled { finish(nil) }
  }
  private var samples = [Float]()
  private var inFlight = false, released = false, cancelled = false
  private var last = 0, voicedUntil = 0, voiceSamples = 0
  private var generation = 0
  private let rate = 16000
  init(_ worker: Recognizer) { self.worker = worker }

  func append(_ data: [Float]) {
    guard !cancelled && !released else { return }
    samples.append(contentsOf: data)
    // Count candidate voiced frames, retaining adjacent unvoiced consonants
    // in the PCM. A loud, high-crossing noise floor must not trigger ASR.
    for offset in stride(from: 0, to: data.count, by: 320) {
      let end = min(data.count, offset + 320)
      var energy: Float = 0
      var flips = 0
      var previous = data[offset]
      for sample in data[offset..<end] {
        energy += sample * sample
        if (sample < 0) != (previous < 0) { flips += 1 }
        previous = sample
      }
      let count = end - offset
      if energy > Float(count) * 0.000014 && flips * 3 < count {
        voicedUntil = samples.count - data.count + end
        voiceSamples += count
      }
    }
    if voicedUntil == 0 && samples.count > rate / 2 { samples = Array(samples.suffix(rate / 4)) }
    if samples.count > 30 * rate {
      finish("Decoder fell behind. Try a smaller model.")
      return
    }
    pump()
  }
  func release() {
    released = true
    pump()
  }
  func cancel() {
    cancelled = true
    worker.stop()
    samples.removeAll()
    draft = Utterance()
    latest = nil
    preview("")
    insert = { _ in }
    finish = { _ in }
    format = { $0 }
  }
  private func pump() {
    guard !cancelled, !finished, !inFlight else { return }
    let boundary = rate * 12
    let rolling = samples.count > boundary
    let pause = voicedUntil > 0 && samples.count - voicedUntil >= rate
    let final = released || pause || rolling
    guard voiceSamples >= 1280 else {
      if released {
        deliver()
      } else if pause {
        samples.removeAll()
        last = 0
        voicedUntil = 0
        voiceSamples = 0
      }
      return
    }
    // Reuse a completed decode when all subsequent frames were quiet. If the
    // release overlaps a preview, the callback below checks this condition too.
    if !rolling, final, let latest, !latest.isEmpty,
      last == samples.count || last >= voicedUntil + rate / 10
    {
      draft.append(latest, rolling: false)
      self.latest = nil
      samples.removeAll()
      last = 0
      voicedUntil = 0
      voiceSamples = 0
      if released { deliver() }
      return
    }
    let quietTail = samples.count - voicedUntil >= rate / 5 && last < voicedUntil + rate / 10
    guard final || quietTail || (samples.count - last >= 12800 && voicedUntil > last) else {
      return
    }
    latest = nil
    let count = min(samples.count, boundary)
    let window = Array(samples.prefix(count))
    if final {
      let retained = rolling ? rate * 3 / 2 : 0
      samples = Array(samples.dropFirst(count - retained))
      last = retained
      voicedUntil = max(0, voicedUntil - count)
      voiceSamples = min(voicedUntil, max(0, samples.count - retained))
      if voicedUntil > 0 { voicedUntil += retained }
    } else {
      last = count
    }
    inFlight = true
    generation += 1
    let ticket = generation
    DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self] in
      if let self, self.generation == ticket && self.inFlight && !self.cancelled {
        self.finish("Speech engine timed out. Try a smaller model.")
      }
    }
    worker.decode(window) { [weak self] output in
      guard let self, !self.cancelled else { return }
      self.inFlight = false
      guard let output else {
        self.finish("Local decoder stopped. Check the model and retry.")
        return
      }
      let text = output.trimmingCharacters(in: .whitespacesAndNewlines)
      if final {
        self.draft.append(text, rolling: rolling)
      } else {
        self.latest = text
      }
      if !self.released {
        var visible = self.draft
        if !final { visible.append(text, rolling: false) }
        self.preview(String(self.format(String(visible.text.suffix(900))).suffix(150)))
      }
      self.pump()
    }
  }
}
