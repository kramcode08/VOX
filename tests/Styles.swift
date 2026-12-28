import Foundation
@main struct Styles {
    static func main() {
        var p = Preferences()
        let sentence = "Kal मेरा college presentation hai."
        assert(Writing(p).apply(sentence) == sentence)
        p.dictionary = [Entry(spoken:"vocks",written:"VOX"),Entry(spoken:"a plus",written:"A+$1")]
        assert(Writing(p).apply("Vocks a plus") == "VOX A+$1")
        p.mode = "Clean"
        assert(Writing(p).apply("Um, the the answer is 42 .") == "the answer is 42.")
        p.mode = "Casual"
        assert(Writing(p).apply("I am ready, kal milte hain") == "I’m ready, kal milte hain")
        p.mode = "Professional"
        assert(Writing(p).apply("can you please send it") == "Could you please send it?")
        p.mode = "Developer"
        assert(Writing(p).apply("type script foo_bar open paren id close paren semicolon") == "TypeScript foo_bar(id);")
        p.alternate = "Fn"
        assert(!p.valid)
        print("Styles, dictionary, Unicode and conflicting bindings passed")
    }
}
