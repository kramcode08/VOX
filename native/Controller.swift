import AVFoundation
import Cocoa
import ServiceManagement

final class Controller {
  static let shared = Controller()
  private lazy var menu = MenuBar()
  private let hud = HUD(), keys = Shortcut(), models = Models()
  private var prefs = Preferences.current
  private var session: Session?
  private var testing = false, testResult = "", message = "", navigate = ""
  private var shortcutSession = false
  private weak var main: NSWindow?
  private var tick: Timer?
  private var devices = [[String: String]]()
  private var lastRefresh = Date.distantPast
  private var micStatus: String {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized: return "Allowed"
    case .notDetermined: return "Not requested"
    default: return "Blocked"
    }
  }
  private func syncKeys() {
    keys.primary = prefs.primary
    keys.alternate = prefs.alternate
    keys.cancel = prefs.cancel
  }
  private func problem(_ text: String) {
    message = text
    hud.notice(text)
  }
  private func open(_ page: String) {
    navigate = page
    NSApp.activate(ignoringOtherApps: true)
    main?.makeKeyAndOrderFront(nil)
  }
  func launch() -> String {
    signal(SIGPIPE, SIG_IGN)
    main =
      NSApp.windows.first { $0.title == "VOX" }
      ?? NSApp.windows.first { $0.canBecomeKey && !($0 is NSPanel) }
    main?.isRestorable = false
    main?.isReleasedWhenClosed = false
    models.scan()
    syncKeys()
    keys.callback = { [weak self] event, name in
      DispatchQueue.main.async { self?.key(event, name) }
    }
    keys.install()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.installMenu() }
    for name in [
      NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
      NSWorkspace.screensDidSleepNotification,
    ] {
      NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) {
        [weak self] _ in self?.cancel()
      }
    }
    NotificationCenter.default.addObserver(
      forName: NSApplication.willTerminateNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.cancel() }
    NotificationCenter.default.addObserver(
      forName: NSWindow.didResignKeyNotification, object: main, queue: .main
    ) { [weak self] _ in self?.testing = false }
    return prefs.complete && prefs.background ? "background" : "open"
  }
  private func installMenu() {
    menu.update = { [unowned self] in
      self.menu.populate([
        ("Open VOX", "Overview"), ("", ""),
        (self.session == nil ? "Start Dictation" : "Stop Dictation", "manual"),
        (self.session == nil ? "" : "Cancel Dictation", self.session == nil ? "" : "cancel"),
        ("Shortcut · " + self.prefs.primary + (self.keys.active ? " enabled" : " unavailable"), ""),
        ("Microphone · " + (self.session?.active == true ? "Listening" : self.micStatus), ""),
        ("", ""), ("Settings…", "General"), ("Quit VOX", "quit"),
      ])
    }
    menu.select = { [unowned self] id in
      switch id {
      case "quit":
        self.cancel()
        NSApp.terminate(nil)
      case "manual":
        if let session = self.session { session.release() } else { self.begin(.dictate) }
      case "cancel": self.cancel()
      default: self.open(id)
      }
    }
  }
  private func key(_ event: Shortcut.Action, _ name: String) {
    if event == .lost {
      cancel()
      problem("Keyboard monitoring interrupted. Try again.")
      return
    }
    if testing {
      if event == .down || event == .up || event == .cancel {
        testResult = name + (event == .up ? " released" : " detected")
      }
      return
    }
    switch event {
    case .down:
      if let session {
        if prefs.behavior == "Toggle" || !shortcutSession { session.release() }
      } else if prefs.complete {
        begin(.dictate, byKey: true)
      }
    case .up:
      if shortcutSession && prefs.behavior == "Hold" { session?.release() }
    case .cancel:
      if hud.positioning { hud.close() }
      cancel()
    case .typing:
      if session?.intent == .dictate { cancel() }
    case .lost: break
    }
  }
  func cancel() { session?.end(nil, cancel: true) }
  private func requestMic() {
    if micStatus == "Blocked" {
      settings("Privacy_Microphone")
    } else {
      AVCaptureDevice.requestAccess(for: .audio) { _ in }
    }
  }
  private func begin(_ intent: Session.Intent, byKey: Bool = false) {
    guard session == nil else { return }
    testing = false
    if hud.positioning { hud.close() }
    message = ""
    guard micStatus == "Allowed" else {
      requestMic()
      problem("Allow microphone access, then try again.")
      return
    }
    if intent != .meter
      && (!models.ready.contains(prefs.model)
        || !FileManager.default.fileExists(atPath: prefs.selected.location.path))
    {
      problem("Install a model in Transcription or wait for verification.")
      return
    }
    shortcutSession = byKey
    let run = Session(intent: intent, prefs: prefs, hud: hud)
    session = run
    run.completed = { [weak self] error in
      guard let self else { return }
      self.tick?.invalidate()
      self.session = nil
      self.shortcutSession = false
      if let error {
        self.problem(error)
      } else if self.prefs.sound {
        NSSound(named: "Pop")?.play()
      }
    }
    run.captureChanged = { [weak self] in self?.menu.icon($0) }
    do {
      if prefs.sound { NSSound(named: "Tink")?.play() }
      try run.start()
      if byKey {
        tick = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
          guard let self else { return }
          if !self.keys.active {
            self.cancel()
            self.problem("Shortcut monitoring stopped.")
          } else {
            self.keys.checkRelease()
          }
        }
      }
    } catch VoxError.problem(let reason) { run.end(reason) } catch {
      run.end("Unable to launch local speech engine.")
    }
  }
  private func settings(_ pane: String) {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?" + pane) {
      NSWorkspace.shared.open(url)
    }
  }
  func handle(_ request: [String: Any]) -> String {
    let action = request["action"] as? String ?? ""
    switch action {
    case "launch": return launch()
    case "positionBar":
      if session == nil { hud.togglePositioning() }
    case "resetBar":
      hud.resetPosition()
      if session == nil && !hud.positioning { hud.togglePositioning() }
    case "close":
      if hud.positioning { hud.close() }
      testing = false
      if session?.intent != .dictate { cancel() }
      return ""
    case "save":
      if let object = request["prefs"] as? [String: Any],
        let data = try? JSONSerialization.data(withJSONObject: object),
        let next = try? JSONDecoder().decode(Preferences.self, from: data), next.valid,
        session == nil
      {
        prefs = next
        prefs.store()
        syncKeys()
        testResult = ""
        message = ""
      } else {
        message = "Stop the current test or resolve conflicting shortcut settings."
      }
    case "login":
      do {
        if SMAppService.mainApp.status == .enabled {
          try SMAppService.mainApp.unregister()
        } else {
          try SMAppService.mainApp.register()
        }
        message =
          SMAppService.mainApp.status == .requiresApproval
          ? "Approve VOX under Login Items in System Settings." : ""
      } catch { message = "Move VOX to Applications and check System Settings → Login Items." }
    case "mic": requestMic()
    case "ax":
      if !AXIsProcessTrusted() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        settings("Privacy_Accessibility")
      }
    case "keys":
      if !CGPreflightListenEventAccess() { _ = CGRequestListenEventAccess() }
      if !CGPreflightListenEventAccess() { settings("Privacy_ListenEvent") }
      keys.install()
    case "test":
      if session == nil {
        testing = !testing
        testResult = ""
      }
    case "meter": begin(.meter)
    case "practice": begin(.practice)
    case "stop": session?.release()
    case "cancel": cancel()
    case "download": models.install(prefs.selected)
    case "cancelDownload": models.cancel()
    case "import":
      let chooser = NSOpenPanel()
      chooser.message =
        "Import " + prefs.selected.file + " • VOX will verify and copy it into Application Support."
      chooser.allowsMultipleSelection = false
      if chooser.runModal() == .OK, let url = chooser.url {
        models.install(prefs.selected, from: url)
      }
    case "dismiss": message = ""
    default: break
    }
    if Date().timeIntervalSince(lastRefresh) > 3 {
      if !keys.active { keys.install() }
      devices = Capture.devices.map { ["id": $0.uniqueID, "name": $0.localizedName] }
      lastRefresh = Date()
    }
    let state: [String: Any] = [
      "prefs": (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(prefs))) ?? [:],
      "mic": micStatus, "ax": AXIsProcessTrusted(), "tap": keys.active, "devices": devices,
      "testing": testing, "positioning": hud.positioning,
      "testResult": testResult, "ready": Array(models.ready), "loading": models.loading,
      "progress": models.progress, "modelStatus": models.status, "message": message,
      "navigate": navigate,
      "login": SMAppService.mainApp.status == .enabled, "active": session?.active == true,
      "busy": session != nil, "level": session?.level ?? 0, "ending": session?.ending == true,
    ]
    navigate = ""
    guard let data = try? JSONSerialization.data(withJSONObject: state) else { return "{}" }
    return String(decoding: data, as: UTF8.self)
  }
}
