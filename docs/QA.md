# VOX engineering log and test report

## 0.1.9 · Browser cursor discovery

- Reproduced the missing cursor in a fresh Brave profile. Repeating only AXFocusedUIElement returned no value. Reading the application role first exposed the focused editable control and its selection. VOX requests this on demand and briefly retries discovery before opening the microphone. It does not change browser settings.
- A normal Brave tab, two rich text fixtures with and without an explicit textbox role, and a textarea all received the three-line test in one paste with no Enter key. A password field, a selection, and cursor movement were rejected. The test page checks its own text and paste count.
- The browser tests use local HTML in disposable profiles. They do not exercise live ChatGPT, Claude or Gemini accounts, physical Fn events or live microphone input.

All 14 native and WebKit fixtures reported their expected results. Shortcut, bar, clipboard, speech and list checks passed. The paced speech sample delivered once, 576 ms after simulated release. The signed app matched the archive, SHA-256 `44ae0381b540419403ae2a3710d5a9bb609adab9768b23277395c2a85ac06ebb`.

## 0.1.8 · Verifying a paste while an editor refreshes

- Reproduced the prior focus warning with an offline composer that temporarily blurred during an edit and another that replaced its field after receiving the paste. Both editors ultimately had all the text. This establishes a failure in the old verification logic. It does not prove which event occurred during any live dictation.
- The pre-paste check still rejects changes to the application, field, cursor, selection, secure input or clipboard. After dispatch, verification has its own bounded timer. A replacement field requires the original window, identifier, role and matching range. A missing caret can be handled by checking the original control's length change and exact inserted text. An incomplete or ambiguous result is never sent again.
- Passed all 14 disposable editor cases, including partial then complete, field replacement, dismissed caret, persistent prefix only, blocked paste, cursor movement, selection and cancellation. Exactly one paste reached each web editor.
- The release path now waits for queued audio callbacks before finishing recognition. An idle capture test verified queue ordering without starting the microphone. Microphone timing still requires user testing.
- Passed shortcut, clipboard, bar, style, list, failure, noise and rolling-window tests. The 11-second paced sample delivered once, 565 ms after simulated release. The 22-second sample contained 44 words and four expected occurrences of “country”.
- The signed archive matched the packaged app. ZIP SHA-256 `061c4f253192831c9600bc95106226edd1afb3ca6e89f01873d23cea71b1c17f`.

## 0.1.7 · One paste on release

This version supersedes the earlier progressive typing and line-feed-only clipboard behavior. Audio and draft text stay in memory. One local clipboard paste contains the full formatted utterance. The app tries to restore previous clipboard representations and skips restoration when a newer copy exists. Clipboard managers may still capture the text.

- Confirmed no insertion before release, one insertion after it and no automatic Return. An offline WebKit composer received the count and ordered list in exactly one paste each, with no trailing blank lines. A native text editor retained focus, the surrounding words and the two expected phrases. Cancellation, selected text, a cursor move, a delayed edit and a rejected edit all passed. Additional tests covered multiple clipboard representations, newer copies and sensitive clipboard markers.
- Measured from simulated release through edit verification with the packaged worker and Turbo. The synthetic count took 266 ms, the out-of-order list took 408 ms in isolation and 1565 ms with other tests running, and the public 11-second fixture took 653 ms. These are single runs on this Mac, without microphone or physical key latency. Actual ChatGPT and live Fn behavior remain hands-on checks.
- A shorter encoder context for all durations produced repetition on the 22-second rolling fixture. Retaining full context above eight seconds restored the expected 44 words and four occurrences of “country”. The short path retries with full context on unusually dense or repeated output. Style, list, silence, noise, cancellation, key handler and bar checks passed.
- Verified the extracted archive matched the signed application. ZIP SHA-256 `d6a19e6e25040182630d7386e7086e039fb06288192447fa839f5c84596badde`.

## 0.1.6 · Actual line feeds in ChatGPT

- Replaced the special Unicode separator in the ChatGPT path with a targeted paste containing only a single line feed. The old separator passed a WebKit layout test but the user still saw inline output. The new tests inspect each paste payload and require actual newlines without substituting other separators. All other text is typed directly.
- Tested a spoken standalone count with synthetic speech and Turbo. The formatter produced exactly three digits separated by two line feeds. Also verified compact comma-separated counts, Roman Hinglish, punctuation and ordinary numeric phrases. An offline WebKit textarea held exactly the five expected characters. The offline rich editor displayed the three digits on separate lines and included two extra line feeds at the end of its innerText. The test reports trailing breaks separately. It does not erase them.
- Verified on an isolated pasteboard that the prior empty state, multiple items and custom representations survive, concealed items are refused and a newer copy is preserved. A live clipboard can change concurrently or be subject to macOS privacy restrictions. Restoration is best effort.
- The packaged Turbo worker also passed the out-of-order three-item test. Measured vertical positions were 26, 44 and 62 CSS pixels.
- Validated native text field insertion, selection refusal, delayed and rejected web edits, silence, cancellation, recording bar, keyboard, styles, model boundaries and streaming. The actual ChatGPT editor, physical Fn and live microphone remain unverified.
- ZIP SHA-256 `6c0c797d5f5f6b01246ba61db6e03d1fb5b51c00f5d2d0541fd87efc51e986cc`.

## 0.1.5 · Out-of-order list items

- Added tests for fillers after counted headings and items spoken first, third, second. Trials include lists with and without headings, digits, Roman Hinglish, four-item sequences, incomplete labels, duplicate labels and ordinary uses of ordinals. Verified that previously committed text remains unchanged while skipped numbers wait for release.
- Tested the supplied wording in memory across every chunk size. In a separate synthetic speech test using the packaged worker and verified Turbo model, the heading arrived progressively and the three numbered items rendered in numerical order in the offline WebKit composer at vertical offsets of 26, 44 and 62 CSS pixels. The test confirmed the text of each item and no Return events.
- Regression checks passed for shortcuts, recording bar, writing styles, decoder errors, cancellation, noise, silence and rolling boundaries. The paced recording committed its first word at 2.0 seconds of input and ended with 22 words. Live microphone, physical Fn and the actual ChatGPT draft remain hands-on checks.
- Verified signatures and matched the extracted archive against the build. ZIP SHA-256 `5d338c9383d59633a5111e903e9e690d569e4a181c68af6719f1c494388c3df4`.

## 0.1.4 · Lists without a spoken heading

- Verified that Spoken lists was already enabled. The formatter previously required a count and a heading before the first item. It now waits briefly for the next marker and its content when a first item could be a list. A standalone count is handled at release. Ordinary numbers and ambiguous incomplete starts have literal test cases.
- Tested English and Roman Hinglish, digits, ordinals, repeated prefixes, counts, quantities, pauses and partial chunks. Confirmed the first two items commit before the third without erasing text. List formatting remains heuristic. Long introductions and ambiguous quantities can still change the result.
- With synthetic English speech, the packaged worker and local Turbo model progressively produced three items starting directly with “One, call the dentist.” The offline WebKit editor measured the positions of the three numbers at 8, 26 and 44 CSS pixels from the top. The counted two-item control also passed at offsets 26 and 44 below the heading. No Return key was detected. Live dictation and ChatGPT itself still need a hands-on check.
- Passed Swift type checking, key and recording bar tests, style checks, cancellation, silence, white noise and decoder failure checks. The paced English regression committed its first word at 2.1 seconds of input and finished with 22 words.
- ZIP SHA-256 `265e16cfb3b356e166d829f6cca50e98350800fb837270fd441631d2cf8a5185`.

## 0.1.3 · ChatGPT insertion

- A disposable, offline WebKit composer reproduced the empty-field failure with the previous code. AXSelectedText advertised write access and accepted the call, yet the draft length stayed at zero. This isolated reproduction does not establish the exact behavior of ChatGPT.
- For ChatGPT, use targeted Unicode typing from the first edit. Wait up to roughly 1.2 seconds for cursor updates. Never reissue an ambiguous write. A Unicode line separator travels with the next list digit to avoid both Return and an ambiguous trailing line break.
- Verified the same mixed-language draft and numbered lines with ordinary and 600 ms delayed input. No Return key was observed. A blocked editor remained empty after exactly one attempt. Native single and multiline insertion, context preservation and nonempty selection rejection passed.
- Ran the packaged worker and verified local Turbo model with synthetic English speech. The offline composer received progressive text with the heading and both numbered items. The separate paced English regression committed its first word at 2.4 seconds of input and finished with 22 words. Key, bar, style, privacy, list, noise and boundary tests passed.
- Verified one installed VOX bundle and all three access indicators enabled with Turbo and Hinglish selected. Live ChatGPT, Fn and microphone checks remain open. No personal drafts or clipboard data were used.
- ZIP SHA-256 `e11e66cd33634fa921927cec619dabcae97c56a2ce8e2691fcc16db5a795da96`.

## 0.1.2 · Spoken lists and movable recording bar

- Tested digits, words, common Hinglish cues, ordinal markers, conjunctions, natural quantities, normal sentences, revised hypotheses, cuts after each word, and separate speech segments. The formatter runs after overlap reconciliation. It never erases committed text.
- The short synthetic list produced the correct three lines, but did not commit words before the end on one run. The longer two-item fixture produced progressive output in a separate AppKit text view. Verified numbered line breaks, both key nouns, and intact surrounding text with the packaged Turbo worker in Professional mode. No microphone was used.
- Native component tests called the bar view’s own mouse handlers, recreated the HUD using saved defaults, reset it, and checked that the frontmost application did not change. Screen geometry tests covered negative coordinates, bounds and display size changes. These are not a physical mouse or external monitor test.
- Checked keyboard event transitions, five writing modes, silence, cancellation, decoder failure, white noise and rolling windows. The 11-second English fixture committed the first word at 2.0 seconds and ended with 22 words.
- The installed app showed all three permissions enabled. Confirmed Spoken lists and Recording bar were on. Move bar switched to Done without starting a microphone test.
- ZIP SHA-256 `b621cb395da279239b06806b0a04ec3e3b884bac92db56b97da9360fd74504f1`.

## 0.1.1 · Roman-script update

The installed version offers Hinglish and English only. The old automatic language token allowed mid-session script changes. Both modes now select English transcription with no translation. Hinglish adds a Roman prompt. Local transliteration runs before stable-prefix comparison and after optional dictionary substitution.

- Passed all five styles in each language, legacy selection rejection, Romanization of Devanagari numbers, mixed text, dictionary output, Latin names and emoji preservation.
- Re-ran the shortcut, privacy, failure, noise, boundary, decoder and paced streaming tests. The 11-second public English fixture committed its first word at 2.0 seconds of input and finished with 22 words.
- Five synthetic phrases using the macOS Lekha voice passed through the installed worker and verified Turbo model with the Hinglish prompt. All five returned Roman text. Mixed-language spelling and word errors occurred. This was not a live microphone or physical key test.
- Verified the installed VOX language screen showed Hinglish, and the app reported microphone, Accessibility and shortcut access enabled. Only one app bundle was indexed.
- ZIP SHA-256 `5afe6ff706dec3be84295653df7b05e8200f6c1f029fb4c313c92dc9713efeb0`.

## Original 0.1.0 build results

Build 0.1.0 • Apple Silicon • 16 GB RAM • macOS 27.2.1 • Swift 6.3.3 • Rust 1.101.0 • Node 26.9.0

**Status — local test build.** Hardware and third-party application acceptance remain open. No live microphone or physical Fn testing was performed, by request. A prior local multilingual Turbo model matched the published SHA-256 before use. No speech model is packaged or auto-installed.

## Milestone checklist

| Stage | Implemented and exercised | Remaining evidence or limitation |
| --- | --- | --- |
| 1. Foundation | Tauri 2, typed React, native AVFoundation capture, Metal whisper.cpp 1.9.5 worker. Built all components and recognized the upstream JFK fixture. | Capture compiled. Live input, permission prompts, device formats and Bluetooth behavior unverified. |
| 2. Push to talk | Passive event tap, flags and key-up handling, release watchdog, configurable actions, tray. Regression tests covered Fn flag transitions, repeats, Right Option, a custom chord, Escape and conflicting bindings. | Tests supplied event metadata to the handler. Hardware delivery, system conflicts, right Command delivery and a real background hold remain open. |
| 3. Live recognition | Bounded, serial window decoding, stable prefixes, pause and release flush, overlap reconciliation. Paced real speech appeared progressively. Short, silent, noise and rolling-window fixtures exercised. | Chunked recognition can misrecognize or duplicate words at boundaries. Extended sessions, competing GPU workloads and spontaneous speech need trials. |
| 4. Global typing | External AppKit text view and single-line field received English and Hindi between existing words. Multiline text was verified. Selected text was refused. Packaged worker fed a separate editor during playback, retaining focus and surrounding text. | The controls were disposable test programs. Third-party apps, secure controls, focus switching during a write and forced Unicode fallback were not individually certified. |
| 5. Privacy and resilience | Invalid checksum, unavailable decoder, silent input and cancelling with work pending passed. Reviewed storage, network, log and IPC paths. Restart showed persisted settings. No history UI. | No system-wide packet capture, forensic disk test or live device fault injection. Cannot guarantee RAM erasure. |
| 6. Language | Five writing styles, preferred spellings, Unicode and mixed Hindi/English text fixtures passed. Pinned English, Hindi or automatic multilingual decoding with optional Hinglish hints. | Text-rule tests do not establish speech accuracy. Hindi and Hinglish audio remain untested. Styles are rules, with no generative rewrite service. |
| 7. Product | Inspected onboarding, navigated all eight pages, closed/reopened the window, relaunched in background, opened Settings and quit from the menu. Verified native HUD during audio playback. Both binaries target macOS 14.0. Verified the app and re-extracted ZIP with codesign. | Ad hoc local signature only. Login registration, TCC grants, production model downloads/import, real mic indicator and notarization untested. |

## Measurements and fixes

The recording was whisper.cpp's public 16 kHz mono JFK fixture, played through a paced input harness without the microphone. Model was ggml-large-v3-turbo-q8_0.bin. The final paced run first committed at 2.0 seconds of supplied audio and finished with 22 words. The harness asserted both key clauses and exactly two occurrences of “country”. It does not measure word error rate. The final external editor run separately confirmed progressive delivery, unchanged focus and preservation of neighboring text.

| Input to one worker | Final benchmark wall time |
| --- | ---: |
| First two seconds, including startup | 1,208 ms |
| Four seconds | 520 ms |
| Six seconds | 572 ms |
| Eight seconds | 545 ms |
| Ten seconds | 543 ms |
| Whole recording, about 11 seconds | 534 ms |

The first cold run took 6,052 ms and a repeat took 887 ms for the initial request. Startup depends heavily on caching and Metal initialization. Timings are individual measurements on one machine and exclude real microphone startup.

- The 1.25-second excerpt returned three words. A repeated recording of about 22 seconds crossed the 12-second window boundary and produced 44 words with four instances of “country”. The longer fixture was supplied in a batch for boundary testing.
- Four seconds of deterministic white noise initially produced one word. Added energy and zero-crossing checks in short frames. The same fixture now produces none. This heuristic can reject quiet speech and may admit other noise.
- With a crowded menu bar, the accessory menu could be unavailable to the Accessibility inspector immediately after a background launch. It became accessible with another app active. Added explicit reopen handling. Launching VOX again showed the existing window.
- The packaged app was launched again with test preferences cleared. Welcome appeared. Its menu reported that the shortcut was unavailable and microphone permission had not been requested. Close, Open VOX and Quit VOX succeeded. The app was left closed for installation.

## Reproducible checks

The final run built the TypeScript frontend, Swift and Rust bridge, and C++ worker. The suites in scripts/test.sh, tests/editor.sh and tests/pipeline.sh completed using the local Turbo model. The last pipeline run used the executable inside the release app. The SHA-256 of the delivered ZIP is `99671857a9e14d30d6f360b89f61c91848e59813ef87021994da8864d87e88c7`.

See [acceptance checklist](ACCEPTANCE.md) for the remaining live work.
