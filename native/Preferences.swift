import Foundation

struct Entry: Codable { var spoken: String, written: String }
struct Preferences: Codable {
  var complete = false, background = true, hud = true, sound = false
  var theme = "Dark", primary = "Fn", alternate = "Right Option", cancel = "Escape",
    behavior = "Hold"
  var language = "Hinglish", model = "base", device = "", mode = "Raw"
  var automaticLists: Bool? = true
  var dictionary = [Entry]()
  static var current: Preferences {
    guard let data = UserDefaults.standard.data(forKey: "Preferences.v1"),
      var p = try? JSONDecoder().decode(Self.self, from: data)
    else { return Self() }
    if p.language == "Auto" || p.language == "Hindi" {
      p.language = "Hinglish"
      if p.valid { p.store() }
    }
    return p.valid ? p : Self()
  }
  var valid: Bool {
    let chords = Binding.mods.keys.flatMap { prefix in Binding.letters.keys.map { prefix + $0 } }
    let allowed = ["Fn", "Right Option", "Right Command"] + chords
    return allowed.contains(primary) && (allowed + ["Off"]).contains(alternate)
      && (chords + ["Escape"]).contains(cancel)
      && Set([primary, alternate, cancel]).count == 3 && ["Hold", "Toggle"].contains(behavior)
      && ["English", "Hinglish"].contains(language)
      && ["Dark", "Light", "System"].contains(theme)
      && ["Raw", "Clean", "Professional", "Casual", "Developer"].contains(mode)
      && Model.all.contains { $0.id == model } && device.count < 512
      && dictionary.count <= 200
      && dictionary.allSatisfy {
        !$0.spoken.isEmpty && !$0.written.isEmpty && $0.spoken.count <= 60 && $0.written.count <= 60
      }
  }
  func store() {
    if valid, let encoded = try? JSONEncoder().encode(self) {
      UserDefaults.standard.set(encoded, forKey: "Preferences.v1")
    }
  }
  var selected: Model { Model.all.first { $0.id == model } ?? Model.all[1] }
  // Pin the transcription token in both modes. Auto detection can switch
  // the output script between two windows from the same session.
  var locale: String { "en" }
  var hints: String {
    var terms = dictionary.map { RomanText.convert($0.written) }
    if language == "Hinglish" {
      terms.insert("Kal milte hain, let's finish the project. Haan, mujhe samajh aa gaya.", at: 0)
    }
    if mode == "Developer" {
      terms.insert("TypeScript, React, Python, SQL, JavaScript, Node.js", at: 0)
    }
    return terms.joined(separator: ", ")
  }
}
