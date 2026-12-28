import AVFoundation
@_cdecl("vox_free") func voxFree(_ output: UnsafeMutablePointer<CChar>) { free(output) }
@_cdecl("vox_request") func voxRequest(_ input: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
    let allowed = AVCaptureDevice.authorizationStatus(for:.audio) == .authorized
    return strdup(allowed ? "Microphone access granted" : "Microphone access required")
}
