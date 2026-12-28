import Foundation

struct Writing {
  private let mode: String
  private var replacements = [(NSRegularExpression, String)]()
  private var terms = [String: String]()
  private var lookup: NSRegularExpression?
  init(_ prefs: Preferences) {
    mode = prefs.mode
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
      if out.last?.isLetter == true { out += out.hasPrefix("Could you") ? "?" : "." }
    }
    return RomanText.convert(out).trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
