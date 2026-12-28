import Foundation

// A committed prefix is immutable. Re-anchor after revisions by finding the
// longest matching tail close to its previous position. Never send backspaces.
struct Agreement {
  private var previous = [String]()
  private var committed = [String]()
  private var overlap = [String]()
  private var separated = false
  private(set) var provisional = ""
  private func key(_ word: String) -> String {
    let v = word.lowercased().trimmingCharacters(in: .punctuationCharacters)
    return v.isEmpty ? word : v
  }
  private func skip(_ words: [String]) -> Int {
    guard !overlap.isEmpty else { return 0 }
    for n in stride(from: min(10, words.count, overlap.count), through: 1, by: -1) {
      if overlap.suffix(n).map(key) == words.prefix(n).map(key) { return n }
    }
    return 0
  }
  mutating func advance(_ text: String, final: Bool, rolling: Bool = false) -> String {
    let all = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    let words = Array(all.dropFirst(skip(all)))
    var end = words.count
    if !final {
      end = 0
      while end < min(words.count, previous.count) && words[end] == previous[end] { end += 1 }
      end = min(end, max(0, words.count - 1))
    }
    previous = words
    var start = committed.count
    if start > 0 {
      outer: for n in stride(from: min(5, start, words.count), through: 1, by: -1) {
        for offset in [0, -1, 1, -2, 2, -3, 3] {
          let candidate = start + offset
          if candidate >= n && candidate <= words.count
            && words[(candidate - n)..<candidate].map(key) == committed.suffix(n).map(key)
          {
            start = candidate
            break outer
          }
        }
      }
    }
    var piece = ""
    if start < end {
      let added = words[start..<end].joined(separator: " ")
      piece = (separated ? " " : "") + added
      separated = true
      committed = Array(words.prefix(end))
    }
    provisional = final ? "" : words.dropFirst(max(start, end)).joined(separator: " ")
    if final {
      overlap = rolling ? Array(all.suffix(10)) : []
      committed.removeAll()
      previous.removeAll()
    }
    return piece
  }
}

final class Stream {
  let worker: Recognizer
  var insert: (String) -> Void = { _ in }
  var preview: (String) -> Void = { _ in }
  var finish: (String?) -> Void = { _ in }
  var format: (String) -> String = { $0 }
  private var agreement = Agreement()
  var automaticLists = true
  private var lists = SpokenList()
  private var previewTail = ""
  private func deliver(_ text: String) {
    if text.isEmpty || cancelled { return }
    didType = true
    previewTail = String((previewTail + text).suffix(150))
    insert(text)
  }
  private var samples = [Float]()
  private var inFlight = false, released = false, cancelled = false
  private var last = 0, voicedUntil = 0, voiceSamples = 0
  private var generation = 0
  private var didType = false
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
    agreement = Agreement()
    lists = SpokenList()
    previewTail = ""
    preview("")
    insert = { _ in }
    finish = { _ in }
    format = { $0 }
  }
  private func pump() {
    guard !cancelled, !inFlight else { return }
    let boundary = rate * 12
    let rolling = samples.count > boundary
    let pause = voicedUntil > 0 && samples.count - voicedUntil >= rate
    let final = released || pause || rolling
    guard voiceSamples >= 1280 else {
      if released {
        if automaticLists { deliver(lists.consume("", end: true)) }
        if !cancelled { finish(didType ? nil : "No speech detected.") }
      } else if pause {
        samples.removeAll()
        last = 0
        voicedUntil = 0
        voiceSamples = 0
      }
      return
    }
    guard final || samples.count - last >= 12800 else { return }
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
      let text = self.format(output.trimmingCharacters(in: .whitespacesAndNewlines))
      let stable = self.agreement.advance(text, final: final, rolling: rolling)
      self.deliver(self.automaticLists ? self.lists.consume(stable) : stable)
      guard !self.cancelled else { return }
      // Render tentative words with a copy. Only stable tokens change the parser.
      var draft = self.lists
      let pending = self.agreement.provisional
      let suffix =
        self.automaticLists
        ? draft.consume(pending, end: true) : (pending.isEmpty ? "" : " " + pending)
      self.preview(self.previewTail + suffix)
      self.pump()
    }
  }
}
