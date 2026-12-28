import { useState } from "react";
import {
  AudioLines,
  BookOpen,
  ChevronRight,
  Plus,
  ShieldCheck,
  Trash2,
} from "lucide-react";
import { models, modes, pages, type Page } from "./state";
import { Row, Select, Toggle, Wave, type Panel } from "./Controls";
import {
  Permissions,
  ModelPanel,
  Shortcuts,
  Language,
  MicPanel,
} from "./Setup";

function Dictionary({ s, save }: Panel) {
  const [spoken, setSpoken] = useState(""),
    [written, setWritten] = useState("");
  const list = s.prefs.dictionary;
  return (
    <>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (!spoken.trim()) return;
          save({
            dictionary: [
              ...list.filter(
                (t) => t.spoken.toLowerCase() !== spoken.trim().toLowerCase(),
              ),
              {
                spoken: spoken.trim(),
                written: written.trim() || spoken.trim(),
              },
            ],
          });
          setSpoken("");
          setWritten("");
        }}
      >
        <input
          maxLength={60}
          placeholder="Spoken word or phrase"
          aria-label="Spoken word"
          value={spoken}
          onChange={(e) => setSpoken(e.target.value)}
        />
        <input
          maxLength={60}
          placeholder="Preferred spelling"
          aria-label="Preferred spelling"
          value={written}
          onChange={(e) => setWritten(e.target.value)}
        />
        <button
          className="primary"
          disabled={!spoken.trim() || list.length >= 200}
        >
          <Plus />
          Add
        </button>
      </form>
      <p className="hint">
        Up to 200 entries. Add a name on its own to hint the model, or specify a
        replacement. Re-adding a phrase updates its spelling.
      </p>
      <section>
        {list.length ? (
          list.map((word, i) => (
            <Row key={i} title={word.spoken}>
              <span>{word.written}</span>
              <button
                aria-label="Remove"
                onClick={() =>
                  save({ dictionary: list.filter((_, j) => j !== i) })
                }
              >
                <Trash2 />
              </button>
            </Row>
          ))
        ) : (
          <Row
            icon={BookOpen}
            title="Your dictionary is empty"
            detail="Add names, technical terms, or words you use frequently."
          />
        )}
      </section>
    </>
  );
}

const descriptions = [
  "Check your setup and try dictation without leaving VOX.",
  "Choose how VOX runs on this Mac.",
  "Use either shortcut from another app. Check for conflicts before dictating.",
  "Choose what you speak and which microphone listens.",
  "Speech runs on this Mac. Pick a model and a writing style.",
  "Teach VOX how to spell your words.",
  "Your voice stays on this Mac.",
  "A local voice typing utility for macOS.",
];
export function Settings({
  s,
  save,
  send,
  page,
  go,
  setup,
}: { page: Page; go: (v: Page) => void; setup: () => void } & Panel) {
  const p = s.prefs;
  const props = { s, save, send };
  const ready =
    s.ax && s.tap && s.mic === "Allowed" && s.ready.includes(p.model);
  const switcher = (
    key: "background" | "hud" | "sound",
    title: string,
    detail: string,
  ) => (
    <Row title={title} detail={detail}>
      <Toggle
        label={title}
        on={p[key]}
        change={() => save({ [key]: !p[key] })}
      />
    </Row>
  );
  function body() {
    switch (page) {
      case "Overview":
        return (
          <>
            <div className="preview">
              <Wave shortcut={p.primary} />
              <h2>
                {p.behavior === "Hold" ? "Hold" : "Press"} {p.primary} to
                dictate
              </h2>
              <p>
                {p.behavior === "Hold"
                  ? "Release to paste."
                  : "Press again to paste."}{" "}
                Use {p.cancel} to cancel.
              </p>
            </div>
            <section>
              <Row
                title={ready ? "Ready for dictation" : "Setup needs attention"}
                detail={
                  ready
                    ? "Test the shortcut on this keyboard before use."
                    : "Check microphone, access, and your local model."
                }
                icon={ShieldCheck}
              >
                <button onClick={setup}>
                  Review setup
                  <ChevronRight />
                </button>
              </Row>
              <Row
                title={p.language + " · " + p.mode}
                detail={models.find((m) => m[0] === p.model)?.[1] + " model"}
                icon={AudioLines}
              >
                <button onClick={() => go("Transcription")}>Configure</button>
              </Row>
            </section>
            <div className="actions">
              <button onClick={() => send(s.busy ? "stop" : "practice")}>
                {s.busy ? "Stop test" : "Try live preview"}
              </button>
            </div>
          </>
        );
      case "General":
        return (
          <>
            <section>
              <Row
                title="Launch at login"
                detail="Register VOX with macOS Login Items."
              >
                <Toggle
                  label="Launch at login"
                  on={s.login}
                  change={() => send("login")}
                />
              </Row>
              {switcher(
                "background",
                "Start in background",
                "Open only the menu bar item at launch.",
              )}
              <Row title="Appearance">
                <Select
                  label="Theme"
                  value={p.theme}
                  options={["Dark", "Light", "System"]}
                  change={(theme) => save({ theme })}
                />
              </Row>
            </section>
            <section>
              {switcher(
                "hud",
                "Recording bar",
                "Drag the bar while dictating. Hover over it to see live words.",
              )}
              <Row
                title="Bar position"
                detail={
                  s.positioning
                    ? "Drag the floating bar to any screen. Your position saves automatically."
                    : "Move the bar without turning on your microphone."
                }
              >
                <button disabled={s.busy} onClick={() => send("resetBar")}>
                  Reset
                </button>
                <button
                  disabled={s.busy}
                  className={s.positioning ? "primary" : ""}
                  onClick={() => send("positionBar")}
                >
                  {s.positioning ? "Done" : "Move bar"}
                </button>
              </Row>
              {switcher(
                "sound",
                "Sound feedback",
                "Play short sounds at the start and end.",
              )}
            </section>
          </>
        );
      case "Shortcuts":
        return <Shortcuts {...props} />;
      case "Language":
        return (
          <>
            <Language {...props} />
            <p className="hint">
              Choose Hinglish for mixed speech like “Kal meeting kab hai?” or
              English for English-only dictation. Translation is off.
            </p>
            <MicPanel {...props} />
          </>
        );
      case "Transcription":
        return (
          <>
            <ModelPanel {...props} />
            <section>
              <Row title="Writing style" detail={modes[p.mode]}>
                <Select
                  label="Writing style"
                  value={p.mode}
                  options={Object.keys(modes)}
                  change={(mode) => save({ mode })}
                />
              </Row>
              <Row
                title="Spoken lists"
                detail="Say “One call Sam, two send the file, three buy milk” for three numbered lines."
              >
                <Toggle
                  label="Spoken lists"
                  on={p.automaticLists ?? true}
                  change={() =>
                    save({ automaticLists: !(p.automaticLists ?? true) })
                  }
                />
              </Row>
            </section>
            <p className="hint">
              Lists work in every style, including Raw. Use a multiline field.
              VOX formats the whole draft before pasting it once.
            </p>
          </>
        );
      case "Dictionary":
        return <Dictionary {...props} />;
      case "Privacy":
        return (
          <>
            <Permissions {...props} />
            <h3>What stays on this Mac</h3>
            <p>
              VOX stores preferences, dictionary entries, and installed models.
              It keeps audio and recognition text in memory during use, with no
              recording files, transcript history, or analytics.
            </p>
            <p>
              VOX briefly places the finished text on your Mac’s clipboard for
              one paste. It tries to restore the previous clipboard unless you
              copy something else. Clipboard managers may keep a copy.
            </p>
            <p>
              Ending a session releases buffers and stops the decoder. This
              cannot guarantee forensic erasure from memory, system swap, or
              diagnostics. Other apps may save inserted text. Cancel before
              release to discard the draft.
            </p>
            <p>
              Keyboard monitoring checks shortcuts without keeping a keystroke
              log. Only model downloads you request contact Hugging Face.
            </p>
          </>
        );
      case "About":
        return (
          <>
            <section>
              <Row
                icon={AudioLines}
                title="VOX 0.1.8"
                detail="Apple Silicon · macOS 14 or later"
              />
              <Row
                title="Speech engine"
                detail="whisper.cpp 1.9.5 · Metal acceleration"
              />
              <Row title="Desktop" detail="Swift, AppKit, Tauri 2 and React" />
            </section>
            <h3>Using VOX</h3>
            <p>
              Close this window to keep VOX in the menu bar. Place the caret in
              a supported editor with no selection, then use your shortcut.
              Release to paste once. Press {p.cancel} to discard your draft. If VOX cannot
              verify typing, try TextEdit.
            </p>
            <button onClick={setup}>Review setup</button>
          </>
        );
    }
  }
  return (
    <>
      <header>
        <h1>{page}</h1>
        <p>{descriptions[pages.indexOf(page)]}</p>
      </header>
      {body()}
    </>
  );
}
