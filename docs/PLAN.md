# VOX implementation plan

Target macOS 14+ on Apple Silicon. Start with a Tauri 2 shell and a typed local React client. Only the main window can invoke the native bridge. The Swift controller owns all dictation state. No audio goes through WebKit.

1. **Foundation**. Capture 16 kHz mono PCM with AVFoundation and an explicit device selector. Feed an isolated local inference worker over anonymous pipes. Test on the public upstream JFK sample. Verify models against pinned SHA-256 values. Ship no weights. Benchmark first inference separately from warm inference.
2. **Global control**. Observe flagsChanged with key code 63 and the function flag. Check device-side flags for right modifiers. Detect custom chords and repeats. Provide a test that never opens the mic. Stop on lost tap, sleep and missing release. Make a status item, keep the app running on window close.
3. **Background recognition**. Keep provisional and complete windows separate in memory. Merge overlaps, compose the whole draft and issue a single insertion on release. Measure release latency and reject silence.
4. **Insertion**. Pin the app, field and empty UTF-16 selection. Refuse password fields and focus drift. Use one temporary local paste after release and restore the prior clipboard unless it changed. Permit a native edit only if no paste was sent. Verify each edit without retries.
5. **Privacy and resilience**. Terminate worker on cancel, reject stale callbacks, handle device changes, permission failures and stalled workers. Keep transcript out of preferences, logs, persistence and the webview. Audit storage and network paths.
6. **Language**. Multilingual Whisper without translation, optional vocabulary hints, conservative deterministic styles and explicit spoken code symbols. Test Unicode, Hinglish and technical identifiers. Evaluate real bilingual quality separately.
7. **Delivery**. Design a compact native nonactivating HUD, setup flow, privacy explanation and settings. Test builds, exercise the packaged app without mic activation, inspect UI and create a signed local bundle. Document remaining physical tests.

## Feasibility and decisions

Apple's NSEvent.h flags function keys too. Use both the hardware code and the flag. IOLLEvent.h defines separate right modifier masks. Neither guarantees delivery from a keyboard that handles Fn internally. Globe can invoke other system actions. A passive tap cannot reserve a key. Permission probes for a development shell do not establish grants for a new app. AXAttributeConstants.h describes AXSelectedText as read-only, so probe dynamically and verify effects. Do not rewrite an entire AXValue. Clipboard history tools can observe changes and restoration cannot be guaranteed. Mark temporary clipboard text concealed and transient. Never store it on disk.

whisper.cpp provides Metal and multilingual weights including Hindi and English in one package. It decodes windows, with latency and revision costs. sherpa-onnx supports true online ASR but needs a suitable trained streaming model for the actual language pair. Start with the available verified multilingual model, then compare bilingual streaming candidates against recorded opt-in benchmarks before changing engines.

References: [Keyboard settings](https://support.apple.com/guide/mac-help/kbdm162/mac), [CGEvent tap](https://developer.apple.com/documentation/coregraphics/cgevent/tapcreate(tap:place:options:eventsofinterest:callback:userinfo:)), [AX API](https://developer.apple.com/documentation/applicationservices/axuielement_h), [whisper.cpp](https://github.com/ggml-org/whisper.cpp), [model registry](https://huggingface.co/ggerganov/whisper.cpp), [sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/).
