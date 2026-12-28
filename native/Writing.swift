import Foundation

struct Writing {
  private let mode: String
  private let automaticLists: Bool
  private var replacements = [(NSRegularExpression, String)]()
  private var terms = [String: String]()
  private var lookup: NSRegularExpression?
  init(_ prefs: Preferences) {
    mode = prefs.mode
    automaticLists = prefs.automaticLists ?? true
    func rule(_ pattern: String, _ replacement: String) {
      if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
        replacements.append((regex, replacement))
      }
    }
    if ["Clean", "Professional", "Casual"].contains(mode) {
      rule(#"(?<![\p{L}\p{M}\d_])(?:umm+|um|uh+|erm)\b[, ]*"#, "")
      rule(#"\b(the|a|and|to|for|my|this|is|I)\s+\1\b"#, "$1")
      rule(#" +([,.!?])"#, "$1")
      rule(" {2,}", " ")
    }
    if mode == "Professional" {
      rule(#"\bi\b"#, "I")
      rule(
        #"\bthere['’]s (?:actually )?(?=(?:two|three|four|five|six|seven|eight|nine|ten|[2-9]) (?:things|points|steps|tasks|items)\b)"#,
        "There are ")
      rule(#"\bI['’]m\b"#, "I am")
      rule(#"\bI['’]ll\b"#, "I will")
      rule(#"\bcan['’]t\b"#, "cannot")
      rule(#"\bwon['’]t\b"#, "will not")
      rule(#"^hey[, ]+"#, "Hello, ")
      rule(#"^can you please\b"#, "Could you please")
      rule(#"\bthanks a lot\b"#, "Thank you")
    }
    if mode == "Casual" {
      rule(#"\bI am\b"#, "I’m")
      rule(#"\bdo not\b"#, "don’t")
    }
    if mode == "Developer" {
      terms = [
        "type script": "TypeScript", "typescript": "TypeScript", "java script": "JavaScript",
        "javascript": "JavaScript", "python": "Python", "sql": "SQL", "react js": "React.js",
        "react": "React", "inner join": "INNER JOIN", "s q l": "SQL", "node js": "Node.js",
        "open paren": "(", "close paren": ")", "double equals": "==", "fat arrow": "=>",
        "open brace": "{", "close brace": "}", "semicolon": ";", "underscore": "_",
      ]
    }
    for entry in prefs.dictionary {
      terms[RomanText.convert(entry.spoken).lowercased()] = RomanText.convert(entry.written)
    }
    if !terms.isEmpty {
      let options = terms.keys.sorted { $0.count > $1.count }.map(
        NSRegularExpression.escapedPattern
      ).joined(separator: "|")
      lookup = try? NSRegularExpression(
        pattern: #"(?<![\p{L}\p{M}\d_])(?:"# + options + #")(?![\p{L}\p{M}\d_])"#,
        options: .caseInsensitive)
    }
  }
  // Run the dictionary and style rules on the whole utterance so a phrase
  // spanning two decoder windows can still be corrected.
  func compose(_ input: String) -> String {
    let sentence = apply(input)
    guard automaticLists else { return sentence }
    var lists = SpokenList()
    let arranged = lists.consume(sentence, end: true)
    guard mode == "Professional", arranged.contains("\n") else { return arranged }
    return arranged.components(separatedBy: "\n").map { line -> String in
      guard let dot = line.firstIndex(of: "."), Int(line[..<dot]) != nil,
        line[dot...].hasPrefix(". ")
      else { return line }
      let start = line.index(dot, offsetBy: 2)
      guard start < line.endIndex else { return line }
      let body = line[start...]
      var polished = String(line[..<start]) + body.prefix(1).uppercased() + body.dropFirst()
      if polished.last?.isLetter == true { polished += "." }
      return polished
    }.joined(separator: "\n")
  }
  func apply(_ input: String) -> String {
    var out = RomanText.convert(input)
    for (regex, replacement) in replacements {
      out = regex.stringByReplacingMatches(
        in: out, range: NSRange(out.startIndex..., in: out), withTemplate: replacement)
    }
    if let lookup {
      for match in lookup.matches(in: out, range: NSRange(out.startIndex..., in: out)).reversed() {
        if let range = Range(match.range, in: out),
          let preferred = terms[String(out[range]).lowercased()]
        {
          out.replaceSubrange(range, with: preferred)
        }
      }
    }
    if mode == "Developer" {
      for (pattern, token) in [(" (", "("), (" )", ")"), ("( ", "("), (" ;", ";"), (" _ ", "_")] {
        out = out.replacingOccurrences(of: pattern, with: token)
      }
    }
    if mode == "Professional", let first = out.first {
      out = first.uppercased() + out.dropFirst()
      if out.last?.isLetter == true {
        let question = [
          "could you ", "can you ", "would you ", "how do ", "what is ", "where is ", "when is ",
          "why is ",
        ].contains { out.lowercased().hasPrefix($0) }
        out += question ? "?" : "."
      }
    }
    return RomanText.convert(out).trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
