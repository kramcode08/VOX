import Foundation
@main struct StreamTest {
    static func main() throws {
        signal(SIGPIPE,SIG_IGN)
        var a = Agreement()
        assert(a.advance("we write tests",final:false) == "")
        assert(a.advance("we write code today",final:false) == "we write")
        assert(a.advance("we write code today.",final:true) == " code today.")
        assert(a.advance("some more words",final:true,rolling:true) == " some more words")
        assert(a.advance("more words today",final:true) == " today")
        let raw = try Data(contentsOf:URL(fileURLWithPath:".build/whisper.cpp-1.9.5/samples/jfk.wav"))
        let pcm = raw.suffix(from:raw.range(of:Data("data".utf8))!.upperBound+4).withUnsafeBytes { $0.bindMemory(to:Int16.self).map { Float($0)/32768 } }
        let worker = try Recognizer(model:URL(fileURLWithPath:CommandLine.arguments[1]),language:"en",hints:"",executable:URL(fileURLWithPath:".build/vox-asr"))
        let stream = Stream(worker)
        var total = "", early = false, i = 0
        stream.insert = { part in
            early = early || i < pcm.count
            total += part
            print("Committed",part.split(separator:" ").count,"words at",Double(i)/16000)
        }
        var done = false
        stream.finish = { err in
            stream.cancel()
            let text = total.lowercased()
            print("Final words",text.split(separator:" ").count,"early",early)
            precondition(early && err == nil && text.contains("country can do for you") && text.contains("you can do for your country") && text.components(separatedBy:"country").count == 3)
            done = true
        }
        func feed() {
            if i >= pcm.count { stream.release(); return }
            let end = min(i+1600,pcm.count)
            stream.append(Array(pcm[i..<end]))
            i = end
            DispatchQueue.main.asyncAfter(deadline:.now()+0.1) { feed() }
        }
        feed()
        while !done { RunLoop.main.run(until:Date().addingTimeInterval(0.05)) }
    }
}
