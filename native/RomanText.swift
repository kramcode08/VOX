import Foundation

/// Final script guard. Apply to each hypothesis before comparing it to a
/// previous one, so both the overlay and the immutable prefix use Latin text.
enum RomanText {
  private static let devanagari = try! NSRegularExpression(
    pattern: #"[\u0900-\u097F\uA8E0-\uA8FF\u200C\u200D]+"#)
  private static let otherScripts = try! NSRegularExpression(
    pattern: #"[\p{L}&&[^\p{Latin}]]+"#)

  // Conversational spellings for common words where literal transliteration
  // would leave an inherent vowel, a diacritic, or an unfamiliar spelling.
  private static let familiar: [String: String] = [
    "मैं": "main", "में": "mein", "हूँ": "hoon", "हूं": "hoon", "हैं": "hain", "है": "hai",
    "नहीं": "nahi", "नही": "nahi", "हाँ": "haan", "हां": "haan", "कहाँ": "kahan",
    "कहां": "kahan", "यहाँ": "yahan", "वहाँ": "wahan", "क्यों": "kyun", "क्या": "kya",
    "और": "aur", "भी": "bhi", "लिए": "liye", "लिये": "liye", "चाहिए": "chahiye",
    "मुझे": "mujhe", "मेरा": "mera", "मेरी": "meri", "मेरे": "mere", "तुम्हें": "tumhe",
    "आप": "aap", "आज": "aaj", "आ": "aa", "बात": "baat", "साथ": "saath", "काम": "kaam",
    "रहा": "raha", "रही": "rahi", "रहे": "rahe", "करना": "karna", "करने": "karne",
    "करेंगे": "karenge", "जाना": "jaana", "जाएंगे": "jayenge", "मिलते": "milte",
    "मिलना": "milna", "अच्छा": "achha", "अच्छी": "achhi", "ठीक": "theek", "हुआ": "hua",
    "गया": "gaya", "बताना": "batana", "बताओ": "batao", "समझ": "samajh", "बनाना": "banana",
    "थोड़ा": "thoda", "बाहर": "bahar",
    "इंग्लिश": "English", "कॉलेज": "college", "प्रेजेंटेशन": "presentation",
    "प्रेज़ेंटेशन": "presentation", "असाइनमेंट": "assignment", "पाइथन": "Python",
    "पायथन": "Python", "प्रोग्राम": "program", "ऑफिस": "office", "मीटिंग": "meeting",
    "सिंपल": "simple", "लैंग्वेज": "language", "प्रोजेक्ट": "project", "फोन": "phone",
    "मैसेज": "message", "कंप्यूटर": "computer", "ब्रॉ": "bro", "ब्रो": "bro",
  ]

  private static func word(_ source: String) -> String {
    if let preferred = familiar[source] { return preferred }
    guard var text = source.applyingTransform(.toLatin, reverse: false) else { return "" }
    // ICU's inherent final a is usually silent in spoken Hindi. Long ā stays.
    if text.count > 1 && text.last == "a" { text.removeLast() }
    for (key, value) in [
      ("ch", "chh"), ("ś", "sh"), ("ṣ", "sh"), ("ṛ", "d"), ("ṁ", "n"),
      ("ṅ", "n"), ("ñ", "n"), ("m̐", "n"), ("'", ""),
    ] {
      text = text.replacingOccurrences(of: key, with: value)
    }
    text = text.replacingOccurrences(of: "c(?!h)", with: "ch", options: .regularExpression)
    return text.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
  }

  static func convert(_ input: String) -> String {
    guard !input.utf8.allSatisfy({ $0 < 128 }) else { return input }
    var output = input.replacingOccurrences(of: "।", with: ".").replacingOccurrences(
      of: "॥", with: ".")
    for (n, digit) in "०१२३४५६७८९".enumerated() where output.contains(digit) {
      output = output.replacingOccurrences(of: String(digit), with: String(n))
    }
    for match in devanagari.matches(in: output, range: NSRange(output.startIndex..., in: output))
      .reversed()
    {
      if let range = Range(match.range, in: output) {
        let token = String(output[range])
        guard token.unicodeScalars.contains(where: { $0.value != 0x200D && $0.value != 0x200C })
        else { continue }
        output.replaceSubrange(range, with: word(token))
      }
    }
    // A multilingual decoder may also return another script. Keep Latin names,
    // punctuation, numbers and emoji intact while converting non-Latin words.
    for match in otherScripts.matches(in: output, range: NSRange(output.startIndex..., in: output))
      .reversed()
    {
      if let range = Range(match.range, in: output) {
        let roman = String(output[range]).applyingTransform(.toLatin, reverse: false) ?? ""
        output.replaceSubrange(
          range,
          with: otherScripts.stringByReplacingMatches(
            in: roman, range: NSRange(roman.startIndex..., in: roman), withTemplate: ""))
      }
    }
    return String(
      output.unicodeScalars.filter {
        !(0x0900...0x097F).contains($0.value) && !(0xA8E0...0xA8FF).contains($0.value)
      })
  }
}
