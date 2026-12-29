# VOX 0.1.9

A local, push-to-talk macOS utility for Apple Silicon. This is a locally signed test build. The packaged speech pipeline has typed a public recording into another application. Live microphone input, physical Globe delivery, and the compatibility of specific third-party editors still require hands-on acceptance testing.

## First use

1. Move **VOX.app** to Applications before granting permissions. Open it. macOS 14+ on Apple Silicon is the deployment target. Only macOS 27.2.1 was used for this build. The app is ad hoc signed, without an Apple Developer ID or notarization. An internet-distributed copy may be blocked by Gatekeeper. The original local bundle and the source build are the intended ways to run this version.
2. Go through **Permissions**. Microphone enables the live audio input. Accessibility lets VOX verify and edit the active selection. Input Monitoring may be needed for the global key listener. Check **System Settings → Privacy & Security** and restart VOX if necessary. After rebuilding or moving the app, macOS may ask for access again.
3. Under **System Settings → Keyboard**, set the Globe action to **Do Nothing**. Check for other dictation utilities bound to the same key. In **Shortcut**, start the test, hold Fn and release it. Check for both transitions. End the test. If your keyboard handles Fn internally, try Right Option or Right Command. A custom modifier pair and letter or Space also works with keyboards that expose those events. The listener is passive, so selected keys can still activate other commands. Custom letters refer to physical US key positions.
4. Under **Speech model**, pick a model and explicitly download or import its official ggml file. Import creates a verified copy in Application Support. VOX does not bundle weights or download any on launch. If you already have `ggml-large-v3-turbo-q8_0.bin`, choose **Turbo → Import** and select it. The **Ready** badge means its size and SHA-256 matched the pinned [whisper.cpp model registry](https://huggingface.co/ggerganov/whisper.cpp). Use about twice the listed space during installation.

| Model | File size | Intended use |
| --- | ---: | --- |
| Tiny | 78 MB | Low latency, lower accuracy |
| Base | 148 MB | Lightweight default |
| Small | 488 MB | More capacity for varied speech |
| Turbo Q8 | 874 MB | Multilingual candidate used for the English tests |

5. Use **Sound check** and **Try VOX**. Both are optional, end after 20 seconds, and do not type into other apps. Watch the native floating preview. Choose **Finish setup** to enable dictation outside VOX.
6. In an empty TextEdit document, place the caret without selecting any text. Hold Fn, speak a full sentence, release, then wait for the brief completion indicator before typing. The original field stays unchanged until release. Press Escape while speaking to discard the whole draft. An edit already delivered to another app cannot be recalled. A separate menu bar action starts or stops dictation without a shortcut. A continuous session ends after 10 minutes.

Closing the settings window leaves the waveform menu item running. If the menu bar is crowded, launch VOX again to show the window. **General** controls login registration, background launch, floating captions, sounds, and appearance. For a different microphone, use **Language** before starting another session. VOX uses the system default at session start unless a device was selected.

## Moving the recording bar

In **General → Bar position**, click **Move bar**. Drag the small floating pill anywhere on a display and release it to save the position. Click **Done** when finished. This preview does not start your microphone. **Reset** returns to the bottom center of the display. During real dictation you can drag the 104 × 28 point waveform directly, or hover to reveal the latest words. The orange dot means that audio is arriving. The position is stored separately in `BarPlacement.v1`, relative to the usable display area. If a display is unavailable, the bar falls back to an available display.

## Dictating numbered lists

**Transcription → Spoken lists** is on by default in every writing style. In a multiline editor, hold Fn through the whole list. Say “One, call Sam. Two, send the file. Three, buy milk.” VOX starts each item on its own line.

```text
1. call Sam.
2. send the file.
3. buy milk.
```

The formatter also accepts digits, “first, second, third”, “number one, number two”, and Roman Hinglish markers such as “ek, do, teen”. A heading like “There are three things” is optional. Without a heading, VOX looks for the second marker within 36 tokens. A standalone count of three or more consecutive numbers starting at one appears as digits on separate lines when you release Fn. Say “one, two, three” in a single hold to get exactly these rows.

```text
1
2
3
```

VOX needs distinct numbers in the transcript. A single recognized number such as 123 remains intact.

If you say “First, call the dentist. Third, buy milk. Second, send the email,” VOX holds the out-of-order portion until Fn is released. It then puts the email second and the milk third. It sorts only when it finds distinct, consecutive labels with content. If it cannot resolve them, it preserves the spoken order. Pauses and words such as “okay?” between the heading and the first item are supported.

Short pauses are fine. Releasing Fn ends the list. Numbers can be ambiguous, especially inside an item. Say “number two” clearly when needed. Disable Spoken lists to leave numbers inline. Line breaks require a multiline editor. VOX never presses Return to format a draft.

## Speech and insertion

The default Raw mode retains the model's wording and punctuation, normalizes whitespace, and applies your optional dictionary. **Hinglish** (default) and **English** are the only language choices. Both use the English transcription token with translation disabled. Hinglish adds a mixed-language Roman-script prompt. The local formatter romanizes any remaining Devanagari before preview and insertion, including dictionary edits. Hindi speech can still be recognized as Romanized words. VOX does not reject speech based on language. Spelling and word recognition can vary. Previous Auto or Hindi settings migrate to Hinglish. A dictionary entry can supply a vocabulary hint or an exact phrase replacement. Professional, Casual, Clean, and Developer use limited local text rules. They cannot perform general AI rewriting, code generation, or guaranteed spelling correction.

VOX transcribes in the background while you hold the shortcut. The floating preview may change. A pause finishes an audio segment in memory. Longer segments roll at 12 seconds with 1.5 seconds of overlap. Decoding uses a shorter encoder context for up to eight seconds of audio and the standard context for longer windows. Recognition can still make mistakes, especially at window boundaries.

On release, VOX processes the final audio buffers already queued by the microphone. It reuses the last decode if it covers the speech or finishes the remaining audio. It applies your dictionary and style to the complete draft, arranges lists and inserts once. Professional mode also capitalizes numbered items and adds basic punctuation. VOX never presses Return. Hardware, first use, background load and the receiving editor affect latency.

VOX checks the original app, focused field, secure input state and empty selection before pasting. Changing the cursor, typing, switching apps or cancelling can discard the draft. If a paste cannot start safely, a compatible native field can receive one direct accessibility edit instead. VOX verifies caret movement and reads the inserted range when supported. It will not retry a sent paste or replace a whole document. If the editor briefly loses its caret during paste, VOX waits up to about 1.5 seconds for confirmation. A complete result can finish sooner. VOX checks only the inserted range in the original field or an identified replacement in the same window. If the editor keeps only a prefix, VOX warns and stops without duplicating the edit. Some custom editors cannot expose a reliable caret.

### Dictating into a browser

Click inside the message box until you see a blinking cursor, then hold Fn. VOX asks the browser for its accessibility role before checking the focused field. It briefly retries discovery if the browser is still exposing the editor. Wait for the paste before switching tabs. Password fields and highlighted text are excluded. Browser insertion uses the single clipboard paste and skips the direct accessibility edit fallback. No browser extension is required.

## Privacy

For one paste, VOX briefly places the full formatted text on the local clipboard with transient and concealed markers. It holds previous clipboard data in memory and attempts to restore it after verification, unless another copy has taken its place. Unsupported, sensitive or promised data and items over the 16 MiB limit can prevent a paste. Clipboard managers may retain dictated text despite these markers. A crash or failed restoration could leave the text on the clipboard. The microphone test and private preview never write to the clipboard.

AVFoundation feeds memory buffers to a local process over anonymous pipes. Audio and live text remain outside the webview. No audio files, saved transcripts, dictation log, on-disk clipboard backup, telemetry, account, or transcription service are used. Stopping a session discards app references and ends the model process. This cannot guarantee forensic erasure from RAM, swap, diagnostics or other software. The target application controls any text it receives, including its own autosave, sync and undo history.

UserDefaults domain `app.vox.localdictation` holds preferences and dictionary entries in `Preferences.v1`. The app checks for models in `~/Library/Application Support/VOX/Models/`. A requested download contacts Hugging Face and its storage providers and can use a temporary download file. macOS and WebKit may keep routine application metadata. No dictation is submitted to the model host. To remove VOX, disable Launch at login, quit from the menu, remove the app, and remove its preferences and models if desired.

## Build from source

Use an Apple Silicon Mac with Xcode Command Line Tools, Swift 6 in Swift 5 mode, Rust and Cargo, Node.js and npm, CMake 3.31, and Python 3. Network access is needed for initial dependency installation. From this directory run

```sh
npm ci
bash scripts/package.sh
```

The script verifies and builds whisper.cpp 1.9.5, links Metal kernels into the worker, builds the React frontend and Tauri shell, adds the worker and dependency notices, signs both executables locally and checks the bundle. Use `.build/VOX-macOS.zip` or `src-tauri/target/release/bundle/macos/VOX.app` (the target location follows CARGO_TARGET_DIR). Use the packaging script for release builds because the plain Tauri command omits the isolated worker. No weights are fetched as part of the build.

## Tests and engineering notes

After building, supply the verified Turbo model path. The desktop tests use a disposable frontmost editor and require Accessibility for the terminal running them. Let the focused editor remain in front until each test exits. Editor tests temporarily paste complete non-private test phrases through the general clipboard. Use a harmless, replaceable clipboard for those tests.

```sh
bash scripts/test.sh /path/to/ggml-large-v3-turbo-q8_0.bin
bash tests/editor.sh
# Optional Brave checks using only local HTML in disposable browser profiles
bash tests/browser.sh tab rich paragraph plain selection password move
bash tests/pipeline.sh /path/to/ggml-large-v3-turbo-q8_0.bin
# Optional local voice fixture, needs ffmpeg and the macOS 22.05 kHz en-US voice
bash tests/list-audio.sh /path/to/ggml-large-v3-turbo-q8_0.bin
bash tests/list-audio.sh /path/to/ggml-large-v3-turbo-q8_0.bin .build/vox-asr chatList
bash tests/list-audio.sh /path/to/ggml-large-v3-turbo-q8_0.bin .build/vox-asr chatThree
bash tests/list-audio.sh /path/to/ggml-large-v3-turbo-q8_0.bin .build/vox-asr chatOrder
bash tests/list-audio.sh /path/to/ggml-large-v3-turbo-q8_0.bin .build/vox-asr chatCount
```

See the [implementation plan](docs/PLAN.md), [milestone and QA log](docs/QA.md), and [manual acceptance checklist](docs/ACCEPTANCE.md). Open source notices are included in the app's Resources directory.
