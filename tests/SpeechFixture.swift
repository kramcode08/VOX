import AVFoundation

// Generate only this non-private test phrase, directly to an anonymous pipe.
let engine = AVSpeechSynthesizer()
let phrase = AVSpeechUtterance(
  string: CommandLine.arguments.contains("chatCount")
    ? "One, two, three."
    : CommandLine.arguments.contains("chatOrder")
      ? "There are actually three things, okay? First, call the dentist. Third, buy milk. Second, send the email."
      : CommandLine.arguments.contains("chatThree")
        ? "One, call the dentist. Two, send the email. Three, buy milk on the way home from work this evening."
        : "There are two things. One, call the dentist and make an appointment for next week. Two, send the email before the end of the day."
)
phrase.voice = AVSpeechSynthesisVoice(language: "en-US")
var done = false
engine.write(phrase) { buffer in
  guard let pcm = buffer as? AVAudioPCMBuffer, pcm.frameLength > 0 else {
    done = true
    return
  }
  guard pcm.format.sampleRate == 22050, let ptr = pcm.floatChannelData?.pointee else { exit(2) }
  FileHandle.standardOutput.write(Data(bytes: ptr, count: Int(pcm.frameLength) * 4))
}
let deadline = Date().addingTimeInterval(12)
while !done && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
