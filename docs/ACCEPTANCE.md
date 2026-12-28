# Hands-on acceptance checklist

These checks remain open. Use a disposable document and non-sensitive test phrases. Keep the microphone off outside explicit tests. Do not send test messages.

## Setup and accessibility

- [ ] Launch the delivered app from Applications. Approve microphone, Accessibility and any necessary Input Monitoring requests. Confirm that each status reflects macOS. Try denying access first and confirm the corresponding feature remains unavailable.
- [ ] Use Shortcut → Test shortcut. Press, hold and release Fn. Check both edges. Try Right Option, Right Command, a custom combination, and a conflicting shortcut. Check the configured cancel binding and toggle behavior.
- [ ] Verify model import and a separate requested download. Cancel one download. Test insufficient space, offline failure and an incorrect model. Check a verified model survives a restart.
- [ ] Test the microphone input, then preview one sentence. Check the waveform, caption and macOS recording indicator only while capture is active. Test the sound and widget toggles.
- [ ] Verify a login item on the installed copy. Relaunch after signing out and confirm the chosen startup behavior. Reopen from Finder and menu bar.

## Live dictation

- [ ] In TextEdit, place the caret between two known words with no selection. Hold the shortcut and speak for 8–12 seconds. Confirm the editor stays unchanged while talking and through pauses. Verify one paste after release with the correct spacing, surrounding text, focus and clipboard restoration. Measure the delay.
- [ ] Repeat with a short phrase, quiet speech, long pauses, room noise and several minutes of continuous speech. Check recognition around 12-second boundaries and release. Verify that the final words are retained if you release Fn immediately after speaking. With the Globe key set to Do Nothing, check that back-to-back sessions do not launch Apple Dictation. Repeat rapidly without waiting, then with a pause for finalization.
- [ ] In an empty unsent ChatGPT Mac draft, hold Fn, say “Hello, kaise ho?” and release. Wait for completion. Check one copy and no automatic submission. Repeat with “One call Sam, two send the file, three buy milk”. Check that 1, 2 and 3 begin separate lines without a spoken heading. Repeat with “There are three things” at the start. Repeat with “Three things, okay? First call Sam, third buy milk, second send the file.” Confirm the file comes second and the milk third after release. In a fresh empty draft say “one, two, three” in one hold. Check that the three digits appear on separate rows before sending anything. Confirm the original clipboard is intact. Discard the test drafts.
- [ ] Run the same checks in a browser text area, WhatsApp draft, Telegram, Gmail draft, Google Docs, Notion, VS Code, Cursor, Discord and Slack. Record app version, field type, observed latency, missing or repeated words, and any refusal. Custom editors that expose no caret should fail explicitly.
- [ ] Test English and Hinglish sentences with proper nouns, numbers, and technical terms. Verify no translation was requested. Check that both the preview and editor use Roman letters, including dictionary words and revised partials.
- [ ] Try a non-empty selection, a secure field and a read-only control. No selected text should be overwritten. Switch windows or move the cursor during speech. Confirm no new input lands in the second location.
- [ ] Press Escape mid-phrase and during finalization. Verify that cancelling before the paste discards the draft. An edit already delivered remains in the editor. Check losing the input device, changing the default mic, interrupted Bluetooth, sleep, app termination, and restarting the worker.

## Privacy

- [ ] With a model installed and network disconnected, run live dictation. Independently monitor connections with the network enabled to check that no audio or transcript leaves VOX.
- [ ] Use a unique, harmless test phrase. Inspect VOX's preference domain, Application Support directory, cache, app logs and the restarted UI for that phrase or an audio file. Exclude the receiving editor from VOX storage checks. Confirm that the original clipboard remains intact.
- [ ] Record a result per environment. Do not infer compatibility for untested editors, systems or devices.
