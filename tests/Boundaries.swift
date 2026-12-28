import Foundation
@main struct Boundaries {
    static func main() throws {
        signal(SIGPIPE,SIG_IGN)
        let raw = try Data(contentsOf:URL(fileURLWithPath:".build/whisper.cpp-1.9.5/samples/jfk.wav"))
        let pcm = raw.suffix(from:raw.range(of:Data("data".utf8))!.upperBound+4).withUnsafeBytes { $0.bindMemory(to:Int16.self).map { Float($0)/32768 } }
        let model = URL(fileURLWithPath:CommandLine.arguments[1])
        func recognize(_ audio:[Float]) throws -> String {
            let stream = Stream(try Recognizer(model:model,language:"en",hints:"",executable:URL(fileURLWithPath:".build/vox-asr")))
            var result = "",done=false
            stream.insert = { result += $0 }
            stream.finish = { _ in done = true }
            stream.append(audio)
            stream.release()
            while !done { RunLoop.main.run(until:Date().addingTimeInterval(0.1)) }
            stream.cancel()
            return result.lowercased()
        }
        let long = try recognize(pcm+pcm)
        let count=long.components(separatedBy:"country").count-1
        print("22 seconds, words:",long.split(separator:" ").count,"country occurrences:",count)
        let short = try recognize(Array(pcm.prefix(20000)))
        print("1.25 seconds, words:",short.split(separator:" ").count)
        var seed = UInt32(42)
        let noise:[Float] = (0..<64000).map { _ in seed = 1664525 &* seed &+ 1013904223; return (Float(seed)/Float(UInt32.max)-0.5)*0.04 }
        let noisy = try recognize(noise)
        print("White noise, words:",noisy.split(separator:" ").count)
        if count != 4 || !noisy.isEmpty { exit(1) }
    }
}
