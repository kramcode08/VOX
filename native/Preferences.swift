import Foundation

struct Entry: Codable { var spoken: String, written: String }
struct Preferences: Codable {
  var complete = false, background = true, hud = true, sound = false
  var theme = "Dark", primary = "Fn", alternate = "Right Option", cancel = "Escape",
    behavior = "Hold"
  var language = "Auto", model = "base", device = "", mode = "Raw"
  var dictionary = [Entry]()
  static var current: Preferences {
    guard let data = UserDefaults.standard.data(forKey: "Preferences.v1"),
      let p = try? JSONDecoder().decode(Self.self, from: data), p.valid
    else { return Self() }
    return p
  }
  var valid: Bool {
    let chords = Binding.mods.keys.flatMap { prefix in Binding.letters.keys.map { prefix + $0 } }
    let allowed = ["Fn", "Right Option", "Right Command"] + chords
    return allowed.contains(primary) && (allowed + ["Off"]).contains(alternate)
      && (chords + ["Escape"]).contains(cancel)
      && Set([primary, alternate, cancel]).count == 3 && ["Hold", "Toggle"].contains(behavior)
      && ["Auto", "English", "Hindi", "Hinglish"].contains(language)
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
  var locale: String { language == "Hindi" ? "hi" : language == "English" ? "en" : "auto" }
  var hints: String {
    var terms = dictionary.map { $0.written }
    if language == "Hinglish" { terms.insert("Hindi, English, Hinglish, हिंदी", at: 0) }
    if mode == "Developer" {
      terms.insert("TypeScript, React, Python, SQL, JavaScript, Node.js", at: 0)
    }
    return terms.joined(separator: ", ")
  }
}
