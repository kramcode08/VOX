import Foundation

/// Consume stable tokens once, *after* Whisper's overlap/revision reconciliation.
/// Keep a short unresolved heading or marker across pauses, never editor text.
struct SpokenList {
  private static let groups = [
    ["one", "first", "ek", "pehla", "pehli", "pahla", "pahli", "1st"],
    ["two", "second", "do", "dusra", "doosra", "dusri", "doosri", "2nd"],
    ["three", "third", "teen", "teesra", "teesri", "3rd"],
    ["four", "fourth", "chaar", "char", "chautha", "4th"],
    ["five", "fifth", "paanch", "panch", "5th"],
    ["six", "sixth", "chhe", "6th"], ["seven", "seventh", "saat", "7th"],
    ["eight", "eighth", "aath", "8th"], ["nine", "ninth", "nau", "9th"],
    ["ten", "tenth", "das", "10th"],
  ]
  private static let headings: Set<String> = [
    "things", "points", "steps", "items", "tasks", "reasons", "options", "issues", "questions",
    "parts", "ways", "examples", "goals", "problems", "changes", "updates", "rules", "tips",
    "ideas",
    "cheezein", "chizein", "cheezen", "chizen", "baatein", "baate", "kaam", "sawaal", "cheez",
  ]
  private static let joins: Set<String> = ["and", "aur", "then"]
  private static let prefixes: Set<String> = ["number", "no", "point", "item", "step"]
  private var previous = ""
  private var total = 0, next = 0, inItem = false, started = false
  private var heading: [String] = []
  private var marker: [String] = []
  private var delimiter = ""
  private var needContent = false
  private var romanHindi = false

  private func key(_ word: String) -> String {
    word.lowercased().trimmingCharacters(in: .punctuationCharacters)
  }
  private func number(_ token: String) -> Int? {
    if let n = Int(token), (1...99).contains(n) { return n }
    return Self.groups.firstIndex { $0.contains(token) }.map { $0 + 1 }
  }
  private mutating func write(_ word: String, to output: inout String) {
    if started { output += " " }
    output += word
    started = true
  }
  private mutating func literal(_ word: String, to output: inout String) {
    output += delimiter
    delimiter = ""
    if next > 1 && next <= total && (word.last == "," || word.last == ";") {
      delimiter = String(word.suffix(1))
      if word.count > 1 { write(String(word.dropLast()), to: &output) }
    } else {
      write(word, to: &output)
    }
    inItem = true
  }
  private mutating func flushPending(to output: inout String) {
    output += delimiter
    delimiter = ""
    let pending = heading + marker
    for word in pending { write(word, to: &output) }
    heading.removeAll()
    marker.removeAll()
    needContent = false
  }
  private mutating func beginItem(to output: inout String) {
    if !heading.isEmpty {
      let title = heading.joined(separator: " ").trimmingCharacters(
        in: CharacterSet(charactersIn: ".,;:–—-"))
      write(title + ":", to: &output)
    }
    output += (started ? "\n" : "") + "\(next)."
    started = true
    next += 1
    inItem = false
    marker.removeAll()
    heading.removeAll()
    delimiter = ""
    needContent = false
  }
  private mutating func accept(_ word: String, to output: inout String) {
    let token = key(word)
    defer { previous = token }
    if needContent {
      if token.isEmpty && ["-", ":", "–", "—", ",", "."].contains(word) { return }
      beginItem(to: &output)
      literal(word, to: &output)
      return
    }
    if !heading.isEmpty && heading.count < 4 && marker.isEmpty
      && ["hain", "hai", "haiin", "are", "hainji", ":", "-", "—"].contains(
        token.isEmpty ? word : token)
    {
      heading.append(word)
      return
    }
    if next > 0 && next <= total && (next == 1 || inItem) {
      if marker.isEmpty && next > 1 && Self.joins.contains(token) {
        marker.append(word)
        return
      }
      if Self.prefixes.contains(token)
        && (marker.isEmpty || (marker.count == 1 && Self.joins.contains(key(marker[0]))))
      {
        marker.append(word)
        return
      }
      // In an English list, "do" is usually a verb, not the second item.
      if number(token) == next && (token != "do" || romanHindi) {
        if token == "ek" || token == "pehla" || token == "pehli" { romanHindi = true }
        marker.append(word)
        needContent = true
        return
      }
      if !heading.isEmpty {
        next = 0
        total = 0
      }
      flushPending(to: &output)
    }
    if let count = number(previous), count >= 2, Self.headings.contains(token),
      !["second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
        .contains(previous)
    {
      romanHindi =
        ["do", "teen", "char", "chaar", "paanch"].contains(previous)
        || ["cheezein", "chizein", "cheezen", "chizen", "baatein", "baate", "kaam", "sawaal"]
          .contains(token)
      total = count
      next = 1
      heading = [word]
      return
    }
    literal(word, to: &output)
  }
  mutating func consume(_ stable: String, end: Bool = false) -> String {
    var output = ""
    for token in stable.split(whereSeparator: { $0.isWhitespace }) {
      accept(String(token), to: &output)
    }
    if end {
      flushPending(to: &output)
      self = Self()
    }
    return output
  }
}
