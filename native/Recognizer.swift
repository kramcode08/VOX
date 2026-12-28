import Foundation

final class Recognizer {
    private let queue = DispatchQueue(label: "vox.decode", qos: .userInitiated)
    private let process = Process()
    private let input = Pipe(), output = Pipe()

    init(model: URL, language: String, hints: String, executable: URL? = nil) throws {
        process.executableURL = executable ?? Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("vox-asr")
        process.arguments = [model.path, language]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let prompt = Data(hints.prefix(1200).utf8)
        queue.async { [self] in try? send(prompt, count: prompt.count) }
    }
    private func send(_ data: Data, count: Int) throws {
        var header = UInt32(count)
        try input.fileHandleForWriting.write(contentsOf: Data(bytes: &header, count: 4) + data)
    }
    private func read(_ count: Int) throws -> Data {
        var result = Data()
        while result.count < count {
            guard let chunk = try output.fileHandleForReading.read(upToCount: count - result.count), !chunk.isEmpty else {
                throw VoxError.problem("Recognition stopped.")
            }
            result.append(chunk)
        }
        return result
    }
    func decode(_ pcm: [Float], then: @escaping (String?) -> Void) {
        queue.async { [self] in
            do {
                try send(pcm.withUnsafeBytes { Data($0) }, count: pcm.count)
                let length = try read(4).withUnsafeBytes { Int($0.loadUnaligned(as: UInt32.self)) }
                guard length <= 65536 else { throw VoxError.problem("Bad decoder response.") }
                let text = String(data: try read(length), encoding: .utf8)
                DispatchQueue.main.async { then(text) }
            } catch { DispatchQueue.main.async { then(nil) } }
        }
    }
    func stop() {
        if process.isRunning { process.terminate() }
        queue.async { [self] in
            try? input.fileHandleForWriting.close()
            try? output.fileHandleForReading.close()
        }
    }
}
