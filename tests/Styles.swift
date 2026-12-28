import Foundation

@main struct Styles {
  static func main() {
    var p = Preferences()
    let sentence = "Kal मेरा college presentation hai."
    assert(p.language == "Hinglish" && p.locale == "en")
    assert(Writing(p).apply(sentence) == "Kal mera college presentation hai.")
    for language in ["English", "Hinglish"] {
      p.language = language
      assert(p.valid && p.locale == "en")
      assert(RomanText.convert(p.hints) == p.hints)
      for mode in ["Raw", "Clean", "Professional", "Casual", "Developer"] {
        p.mode = mode
        let result = Writing(p).apply("मुझे कल के असाइनमेंट के लिए एक पाइथन प्रोग्राम बनाना है।")
        assert(
          result.lowercased() == "mujhe kal ke assignment ke liye ek python program banana hai.")
        assert(Writing(p).apply("Kal मिलते हैं, ठीक है?") == "Kal milte hain, theek hai?")
      }
    }
    assert(RomanText.convert("Meeting २ बजे है।") == "Meeting 2 baje hai.")
    assert(RomanText.convert("English foo_bar ➡️ café 👩‍💻") == "English foo_bar ➡️ café 👩‍💻")
    assert(RomanText.convert("क्या तुम मेरी बात समझ रहे हो?") == "kya tum meri baat samajh rahe ho?")
    p.mode = "Raw"
    p.dictionary = [Entry(spoken: "friend", written: "दोस्त")]
    assert(Writing(p).apply("friend") == "dost")
    p.language = "Hindi"
    assert(!p.valid)
    p.language = "Auto"
    assert(!p.valid)
    p.language = "Hinglish"
    p.dictionary = [
      Entry(spoken: "vocks", written: "VOX"), Entry(spoken: "a plus", written: "A+$1"),
    ]
    assert(Writing(p).apply("Vocks a plus") == "VOX A+$1")
    p.mode = "Clean"
    assert(Writing(p).apply("Um, the the answer is 42 .") == "the answer is 42.")
    p.mode = "Casual"
    assert(Writing(p).apply("I am ready, kal milte hain") == "I’m ready, kal milte hain")
    p.mode = "Professional"
    assert(Writing(p).apply("can you please send it") == "Could you please send it?")
    assert(
      Writing(p).compose("first call Sam third buy milk second send the file")
        == "1. Call Sam.\n2. Send the file.\n3. Buy milk.")
    assert(Writing(p).compose("one two three") == "1\n2\n3")
    p.mode = "Developer"
    assert(
      Writing(p).apply("type script foo_bar open paren id close paren semicolon")
        == "TypeScript foo_bar(id);")
    p.alternate = "Fn"
    assert(!p.valid)
    print("Styles, dictionary, Unicode and conflicting bindings passed")
  }
}
