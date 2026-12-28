import AVFoundation

enum VoxError: Error { case problem(String) }

final class Capture: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate {
  static var devices: [AVCaptureDevice] {
    AVCaptureDevice.DiscoverySession(
      deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified
    ).devices
  }
  private let queue = DispatchQueue(label: "vox.microphone", qos: .userInitiated)
  private let session = AVCaptureSession()
  private var observers = [NSObjectProtocol]()
  private let receive: ([Float]) -> Void
  private let failed: (String) -> Void
  private var stopping = false
  init(receive: @escaping ([Float]) -> Void, failed: @escaping (String) -> Void) {
    self.receive = receive
    self.failed = failed
  }

  func start(_ uid: String) {
    queue.async { [self] in
      let device =
        uid.isEmpty
        ? AVCaptureDevice.default(for: .audio) : Self.devices.first { $0.uniqueID == uid }
      guard let device, let input = try? AVCaptureDeviceInput(device: device),
        session.canAddInput(input)
      else {
        failed("Microphone unavailable. Check the input in Language settings.")
        return
      }
      session.addInput(input)
      let output = AVCaptureAudioDataOutput()
      guard session.canAddOutput(output) else {
        failed("Audio input could not be configured.")
        return
      }
      session.addOutput(output)
      output.audioSettings = [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000.0,
        AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 32,
        AVLinearPCMIsFloatKey: true, AVLinearPCMIsNonInterleaved: false,
      ]
      output.setSampleBufferDelegate(self, queue: queue)
      for (name, object) in [
        (AVCaptureSession.runtimeErrorNotification, session as AnyObject),
        (AVCaptureDevice.wasDisconnectedNotification, device as AnyObject),
        (AVCaptureSession.wasInterruptedNotification, session as AnyObject),
      ] {
        observers.append(
          NotificationCenter.default.addObserver(forName: name, object: object, queue: nil) {
            [weak self] _ in
            self?.failed("Microphone interrupted. Check the connection and try again.")
          })
      }
      session.startRunning()
      if !session.isRunning { failed("Microphone did not start.") }
    }
  }
  func stop(drained: (() -> Void)? = nil) {
    queue.async { [self] in
      stopping = true
      // Already captured buffers were dispatched from this same serial queue.
      // Signal completion behind them without waiting for hardware teardown.
      if let drained { DispatchQueue.main.async { drained() } }
      observers.forEach { NotificationCenter.default.removeObserver($0) }
      observers.removeAll()
      session.stopRunning()
      session.outputs.forEach { session.removeOutput($0) }
      session.inputs.forEach { session.removeInput($0) }
    }
  }
  func captureOutput(
    _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
    from connection: AVCaptureConnection
  ) {
    guard !stopping else { return }
    guard let format = sampleBuffer.formatDescription?.audioStreamBasicDescription,
      format.mSampleRate == 16000, format.mChannelsPerFrame == 1,
      format.mFormatFlags & kAudioFormatFlagIsFloat != 0, format.mBitsPerChannel == 32,
      let data = CMSampleBufferGetDataBuffer(sampleBuffer)
    else {
      failed("This input cannot provide mono 16 kHz audio.")
      return
    }
    let bytes = CMBlockBufferGetDataLength(data)
    var pcm = [Float](repeating: 0, count: bytes / 4)
    guard bytes > 0, bytes % 4 == 0,
      pcm.withUnsafeMutableBytes({
        CMBlockBufferCopyDataBytes(
          data, atOffset: 0, dataLength: bytes, destination: $0.baseAddress!)
      }) == noErr
    else {
      failed("Audio capture interrupted.")
      return
    }
    receive(pcm)
  }
}
