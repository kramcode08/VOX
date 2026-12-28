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
      write(title.hasSuffix("?") ? title : title + ":", to: &output)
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
      && ["hain", "hai", "haiin", "are", "hainji", "okay", "ok", "so", "right", ":", "-", "—"]
        .contains(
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
  // A first item alone is ambiguous. Keep a bounded prefix until the second
  // marker has content, then feed both items through the normal streaming path.
  // Once written, text is never reformatted in the target application.
  private var candidate: [String] = []
  private var awaitingSecondItem = false
  private var atBoundary = true
  private func boundary(_ word: String) -> Bool {
    word.last.map { ".,:;!?–—".contains($0) } ?? false
  }
  private mutating func resolveCandidate(asList: Bool, to output: inout String) {
    if asList {
      next = 1
      total = 99
      let firstIndex = Self.prefixes.contains(key(candidate[0])) ? 1 : 0
      romanHindi = ["ek", "pehla", "pehli"].contains(key(candidate[firstIndex]))
      // The second marker is already known. A quantity within the first item
      // ("wait for two minutes") must not steal its place.
      var content = candidate.dropFirst(firstIndex + 1).dropLast()
      if content.count > 1, let last = content.last, Self.prefixes.contains(key(last)) {
        content = content.dropLast()
      }
      if content.count > 1, let last = content.last, Self.joins.contains(key(last)) {
        content = content.dropLast()
      }
      beginItem(to: &output)
      for word in content { literal(word, to: &output) }
      needContent = true
    } else {
      for word in candidate { accept(word, to: &output) }
    }
    candidate.removeAll()
    awaitingSecondItem = false
  }
  private mutating func route(_ word: String, to output: inout String) {
    let token = key(word)
    let start =
      atBoundary || Self.headings.contains(previous)
      || ["list", "follows", "like", "are", "hain", "hai"].contains(previous)
    defer { atBoundary = boundary(word) }
    if awaitingSecondItem {
      // "First I want to do two things" can introduce a counted list of its own.
      let countHeading = Self.headings.contains(token) && !boundary(candidate.last!)
      resolveCandidate(asList: !countHeading, to: &output)
      accept(word, to: &output)
      return
    }
    if candidate.count == 1 && Self.prefixes.contains(key(candidate[0])) && number(token) != 1 {
      resolveCandidate(asList: false, to: &output)
    }
    if candidate.count >= 36 { resolveCandidate(asList: false, to: &output) }
    if candidate.isEmpty {
      let listActive = next > 0 && (next <= total || needContent)
      let explicit = Self.prefixes.contains(token) || (number(token) == 1 && boundary(word))
      if !listActive && (explicit || (start && number(token) == 1)) {
        candidate = [word]
      } else {
        accept(word, to: &output)
      }
      return
    }

    let prefixed = Self.prefixes.contains(key(candidate[0]))
    let firstIndex = prefixed ? 1 : 0
    if candidate.count > firstIndex + 1, number(token) == 2 {
      let first = key(candidate[firstIndex])
      let last = key(candidate.last!)
      let ordinal = !["one", "1", "ek"].contains(first)
      let linked = Self.joins.contains(last)
      let marked =
        ordinal && token != "two" || boundary(word)
        || Self.prefixes.contains(last) || atBoundary
        || (linked && candidate.count > 1 && boundary(candidate[candidate.count - 2]))
      // Avoid quantities such as "one coffee and two sandwiches" or "one or two days".
      let ambiguous =
        [
          "or", "to", "for", "from", "in", "of", "at", "out", "by", "every", "per", "se", "hundred",
          "thousand", "point", "plus", "minus", "and", "within", "after", "before", "costs",
          "takes", "is", "was", "has", "need", "needs", "want", "buy", "have", "spend", "take",
        ].contains(last)
        || (linked && first != "ek")
      let englishVerb = token == "do" && !["ek", "pehla", "pehli"].contains(first)
      let decimal = last == "point" && !prefixed && !atBoundary && candidate.count == firstIndex + 2
      if !englishVerb && !decimal
        && (marked || !ambiguous
          || (linked && (prefixed || ordinal || boundary(candidate[firstIndex]))))
      {
        awaitingSecondItem = true
      }
    }
    candidate.append(word)
  }
  // Keep only a suffix that jumped over a numbered item. Nothing previously
  // inserted is moved. Release can resolve a complete set of distinct markers.
  private var deferredItems: [String] = []
  private var missing = 0
  private var upperBound = 0
  private static let ordinals: Set<String> = [
    "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth",
    "ninth", "tenth", "1st", "2nd", "3rd", "pehla", "pehli", "pahla", "pahli",
    "dusra", "doosra", "dusri", "doosri", "teesra", "teesri", "chautha", "chauthi",
  ]
  private func label(_ word: String, afterBreak: Bool) -> Int? {
    let token = key(word)
    guard Self.ordinals.contains(token) || (token != "do" && (afterBreak || boundary(word))) else {
      return nil
    }
    return number(token)
  }
  private mutating func enqueue(_ word: String, to output: inout String) {
    if !deferredItems.isEmpty {
      deferredItems.append(word)
      return
    }
    let before = candidate.last.map(key) ?? previous
    let descriptive =
      !atBoundary && ["the", "a", "my", "our", "your", "his", "her", "their"].contains(before)
    if !descriptive && !needContent && !awaitingSecondItem,
      let id = label(word, afterBreak: atBoundary)
    {
      let counted = next > 0 && next <= total && (inItem || !heading.isEmpty)
      let possibleFirst = candidate.count >= 2 && !candidate.allSatisfy { number(key($0)) != nil }
      let expected = counted ? next : 2
      let limit = counted ? total : 99
      if (counted || possibleFirst) && id > expected && id <= limit {
        deferredItems = [word]
        missing = expected
        upperBound = limit
        return
      }
    }
    route(word, to: &output)
  }
  private func orderedSuffix() -> [String] {
    guard !deferredItems.isEmpty else { return [] }
    var items: [Int: [String]] = [:]
    var current = 0
    var separated = true
    for word in deferredItems {
      if let index = label(word, afterBreak: separated), index >= missing, index <= upperBound {
        guard items[index] == nil else { return deferredItems }
        current = index
      }
      items[current, default: []].append(word)
      separated = boundary(word)
    }
    let indexes = items.keys.sorted()
    guard indexes == Array(missing..<(missing + items.count)),
      items.values.allSatisfy({ $0.count > 1 })
    else { return deferredItems }
    return indexes.flatMap { index -> [String] in
      var item = items[index]!
      if item.count > 2, let last = item.last, Self.joins.contains(key(last)) {
        item.removeLast()
      }
      if let last = item.last, last.count > 1, last.last == "," || last.last == ";" {
        item[item.count - 1] = String(last.dropLast())
      }
      return item
    }
  }
  mutating func consume(_ stable: String, end: Bool = false) -> String {
    var output = ""
    for token in stable.split(whereSeparator: { $0.isWhitespace }) {
      // Some decodes omit spaces after the commas in a count.
      let parts = token.split(separator: ",", omittingEmptySubsequences: false)
      if !started, parts.count >= 3,
        parts.enumerated().allSatisfy({
          number(key(String($0.element))) == $0.offset + 1
        })
      {
        for (index, part) in parts.enumerated() {
          enqueue(String(part) + (index + 1 < parts.count ? "," : ""), to: &output)
        }
      } else {
        enqueue(String(token), to: &output)
      }
    }
    if end {
      for word in orderedSuffix() { route(word, to: &output) }
      // A standalone spoken count becomes exact, unpunctuated digit rows.
      let labels = candidate.filter { !["and", "aur", "&"].contains(key($0)) }
      if !started, labels.count >= 3,
        labels.enumerated().allSatisfy({ number(key($0.element)) == $0.offset + 1 })
      {
        output += (1...labels.count).map(String.init).joined(separator: "\n")
      } else {
        resolveCandidate(asList: false, to: &output)
      }
      flushPending(to: &output)
      self = Self()
    }
    return output
  }
}
