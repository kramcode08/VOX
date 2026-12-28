import Foundation

@main struct Lists {
  static func main() {
    let cases = [
      (
        "Two things one I need to do homework two buy milk",
        "Two things:\n1. I need to do homework\n2. buy milk"
      ),
      (
        "There are 2 things, 1 jcdanucin 2 cdaniucdcn",
        "There are 2 things:\n1. jcdanucin\n2. cdaniucdcn"
      ),
      (
        "There are two things. One, call Sam, and two, book tickets.",
        "There are two things:\n1. call Sam\n2. book tickets."
      ),
      (
        "I have three points: first, read. Second, write. Third, test.",
        "I have three points:\n1. read.\n2. write.\n3. test."
      ),
      ("Do cheezein hain, ek chai aur do coffee.", "Do cheezein hain:\n1. chai\n2. coffee."),
      (
        "Two tasks, number one call home, number two leave now.",
        "Two tasks:\n1. call home\n2. leave now."
      ),
      ("2 items 1. apples 2. oranges", "2 items:\n1. apples\n2. oranges"),
      (
        "There are 2 things that cost 1 or 2 dollars.",
        "There are 2 things that cost 1 or 2 dollars."
      ),
      ("There are two things.", "There are two things."),
      ("I need one coffee and two sandwiches.", "I need one coffee and two sandwiches."),
      ("A version 1.2 update costs 2.5 dollars.", "A version 1.2 update costs 2.5 dollars."),
      ("We have two things, one", "We have two things, one"),
      ("Two things one alpha and beta two gamma", "Two things:\n1. alpha and beta\n2. gamma"),
    ]
    for (input, expected) in cases {
      let words = input.split(separator: " ")
      for n in 1...words.count {
        var parser = SpokenList()
        var actual = ""
        for offset in stride(from: 0, to: words.count, by: n) {
          actual += parser.consume(words[offset...].prefix(n).joined(separator: " "))
        }
        actual += parser.consume("", end: true)
        precondition(actual == expected, "\(input) gave \(actual)")
      }
    }
    var a = Agreement()
    var list = SpokenList()
    var text = ""
    for (phrase, last) in [
      ("There are two things one", false), ("There are two things, one call them", false),
      ("There are two things, one call Alex,", true), ("two send the slides", true),
    ] {
      text += list.consume(a.advance(phrase, final: last))
    }
    text += list.consume("", end: true)
    precondition(text == "There are two things:\n1. call Alex\n2. send the slides", text)
    print("Spoken lists passed across chunk sizes, ordinary quantities, revisions and pauses.")
  }
}
