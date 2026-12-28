import Foundation
import CryptoKit

struct Model {
    let id: String, bytes: Int, sha: String
    static let all = [
        Model(id:"tiny", bytes:77691713, sha:"be07e048e1e599ad46341c8d2a135645097a538221678b7acdd1b1919c6e1b21"),
        Model(id:"base", bytes:147951465, sha:"60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe"),
        Model(id:"small", bytes:487601967, sha:"1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b"),
        Model(id:"large-v3-turbo-q8_0", bytes:874188075, sha:"317eb69c11673c9de1e1f0d459b253999804ec71ac4c23c17ecf5fbe24e259a1")
    ]
    var file: String { "ggml-\(id).bin" }
    var location: URL { URL.applicationSupportDirectory.appending(path:"VOX/Models/\(file)") }
    func valid(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe), data.count == bytes else { return false }
        return SHA256.hash(data:data).map { String(format:"%02x",$0) }.joined() == sha
    }
}

final class Models {
    private(set) var ready = Set<String>()
    private(set) var status = ""
    private(set) var loading = false
    private var task: URLSessionDownloadTask?
    private let io = DispatchQueue(label:"vox.models", qos:.utility)
    func scan() {
        for item in Model.all {
            io.async {
                if item.valid(item.location) { DispatchQueue.main.async { self.ready.insert(item.id) } }
            }
        }
    }
    func install(_ item: Model, from source: URL? = nil) {
        guard !loading else { return }
        loading = true
        status = "Verifying model…"
        if let source { io.async { self.verify(item,source) }; return }
        status = "Downloading \(item.file)…"
        let url = URL(string: "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/\(item.file)")!
        let session = URLSession(configuration: .ephemeral)
        task = session.downloadTask(with: url) { url, response, error in
            guard let url, (response as? HTTPURLResponse)?.statusCode == 200, error == nil else {
                self.finish((error as? URLError)?.code == .cancelled ? "" : "Download failed. Retry or import a verified .bin file.")
                return
            }
            self.verify(item,url)
        }
        task?.resume()
        session.finishTasksAndInvalidate()
    }
    func cancel() { task?.cancel() }
    var progress: Double { task?.progress.fractionCompleted ?? 0 }
    private func verify(_ item: Model, _ url: URL) {
        guard item.valid(url) else { finish("Checksum mismatch. Choose the official \(item.file)."); return }
        let fm = FileManager.default
        let dst = item.location
        let tmp = dst.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at:tmp) }
        do {
            try fm.createDirectory(at:dst.deletingLastPathComponent(),withIntermediateDirectories:true)
            try fm.copyItem(at:url,to:tmp)
            guard item.valid(tmp) else { finish("Model copy failed verification."); return }
            if fm.fileExists(atPath:dst.path) { _ = try fm.replaceItemAt(dst,withItemAt:tmp) }
            else { try fm.moveItem(at:tmp,to:dst) }
            DispatchQueue.main.async { self.ready.insert(item.id) }
            finish("")
        } catch { finish("Could not install the model. Check available disk space.") }
    }
    private func finish(_ message:String) {
        DispatchQueue.main.async { self.task = nil; self.loading = false; self.status = message }
    }
}
