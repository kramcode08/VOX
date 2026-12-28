import Foundation

@main struct Lists {
  static func main() {
    let cases = [
      (
        "Three items. First, call home. Third, buy milk, and second, send mail.",
        "Three items:\n1. call home.\n2. send mail.\n3. buy milk"
      ),
      (
        "Three items first go to the third floor second wash",
        "Three items:\n1. go to the third floor\n2. wash"
      ),
      (
        "Do one thing. Oh... There are actually three things, okay? First, do call Alex. third, buy milk, second, send the file.",
        "Do one thing. Oh... There are actually three things, okay?\n1. do call Alex.\n2. send the file.\n3. buy milk"
      ),
      (
        "Three points first read third test second write",
        "Three points:\n1. read\n2. write\n3. test"
      ),
      ("Three things. 1. read. 3. test. 2. write.", "Three things:\n1. read.\n2. write.\n3. test."),
      (
        "First call home, third buy milk, second email Sam.",
        "1. call home\n2. email Sam.\n3. buy milk"
      ),
      ("First read third test second write", "1. read\n2. write\n3. test"),
      (
        "Three tasks third test second write first read", "Three tasks:\n1. read\n2. write\n3. test"
      ),
      (
        "Three things first visit the third floor second read third write",
        "Three things:\n1. visit the third floor\n2. read\n3. write"
      ),
      ("Three things first read third test", "Three things:\n1. read third test"),
      (
        "Four items first red fourth blue third green second yellow",
        "Four items:\n1. red\n2. yellow\n3. green\n4. blue"
      ),
      (
        "Teen cheezein hai, pehla call, teesra chai, doosra mail.",
        "Teen cheezein hai:\n1. call\n2. mail.\n3. chai"
      ),
      (
        "One, wait for two minutes, two, go home, three, call Sam.",
        "1. wait for two minutes\n2. go home\n3. call Sam."
      ),
      ("First we need two hours.", "First we need two hours."),
      ("One, two, three.", "1\n2\n3"),
      ("1,2,3.", "1\n2\n3"),
      ("One two and three.", "1\n2\n3"),
      ("1. 2. 3.", "1\n2\n3"),
      ("Ek, do, teen.", "1\n2\n3"),
      ("The code is 123.", "The code is 123."),
      ("1, 2, 3", "1\n2\n3"),
      ("One point two percent.", "One point two percent."),
      ("One hundred two dollars.", "One hundred two dollars."),
      (
        "First I want to do two things. One call home, two make tea.",
        "First I want to do two things:\n1. call home\n2. make tea."
      ),
      (
        "Here are my steps one read two write three review",
        "Here are my steps\n1. read\n2. write\n3. review"
      ),
      ("One, two, three, go!", "One, two, three, go!"),
      ("My number one priority is rest.", "My number one priority is rest."),
      ("I need two days.", "I need two days."),
      (
        "One call Sam two send the file three buy milk.",
        "1. call Sam\n2. send the file\n3. buy milk."
      ),
      ("1. call Sam 2. send the file 3. buy milk.", "1. call Sam\n2. send the file\n3. buy milk."),
      ("First, read, second, write, and third, test.", "1. read\n2. write\n3. test."),
      (
        "Number one call Sam, number two send the file, number three buy milk.",
        "1. call Sam\n2. send the file\n3. buy milk."
      ),
      ("My list: 1 milk, 2 tea, 3 coffee.", "My list:\n1. milk\n2. tea\n3. coffee."),
      ("Ek call karo, do mail bhejo, teen ghar jao.", "1. call karo\n2. mail bhejo\n3. ghar jao."),
      ("One coffee and two sandwiches.", "One coffee and two sandwiches."),
      ("One or two days.", "One or two days."),
      ("First I will check the price.", "First I will check the price."),
      ("One call, two", "One call, two"),
      ("I need one or two files.", "I need one or two files."),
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
    var reorder = SpokenList()
    precondition(reorder.consume("Three points first call Sam.") == "Three points:\n1. call Sam.")
    precondition(reorder.consume("Third buy milk,").isEmpty)
    precondition(reorder.consume("second email Alex.").isEmpty)
    precondition(reorder.consume("", end: true) == "\n2. email Alex.\n3. buy milk")
    var streaming = SpokenList()
    precondition(streaming.consume("One call Sam,").isEmpty)
    precondition(streaming.consume("two email") == "1. call Sam\n2. email")
    precondition(streaming.consume("John, three leave now.", end: true) == " John\n3. leave now.")
    precondition(streaming.consume("Finish.", end: true) == "Finish.")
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
