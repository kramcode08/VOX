import { useState } from "react";
import {
  ArrowRight,
  ArrowLeft,
  AudioLines,
  BookOpen,
  Check,
  Info,
  Keyboard,
  Languages,
  LayoutGrid,
  LockKeyhole,
  Settings2,
  ShieldCheck,
  SlidersHorizontal,
  X,
} from "lucide-react";
import { pages, useNative } from "./state";
import { Mark, Row, Wave, type Save, type Send } from "./Controls";
import {
  Permissions,
  ModelPanel,
  Shortcuts,
  Language,
  MicPanel,
} from "./Setup";
import { Settings } from "./Settings";
import "./style.css";

const icons = [
  LayoutGrid,
  Settings2,
  Keyboard,
  Languages,
  SlidersHorizontal,
  BookOpen,
  ShieldCheck,
  Info,
];
const steps = [
  "Welcome",
  "Permissions",
  "Shortcut",
  "Speech model",
  "Sound check",
  "Try VOX",
];
export function App() {
  const { s, page, go, run, fault } = useNative();
  const [step, setStep] = useState(0),
    [review, setReview] = useState(false);
  if (fault || !s)
    return (
      <div className="load">
        <Mark />
        {fault && <button onClick={() => run()}>Reconnect to VOX</button>}
      </div>
    );
  const p = s.prefs,
    setup = !p.complete || review;
  const save: Save = (part) => void run("save", { ...p, ...part });
  const send: Send = (id) => void run(id);
  const props = { s, save, send };
  const leave = () => {
    if (s.positioning) send("positionBar");
    if (s.testing) send("test");
    if (s.busy) send("cancel");
  };
  function finish() {
    leave();
    save({ complete: true });
    setReview(false);
    go("Overview");
    setStep(0);
  }
  const headline = [
    "Welcome to VOX",
    "Connect to macOS",
    "Choose your shortcut",
    "Choose a local voice model",
    "Check your microphone",
    "Try live dictation",
  ];
  const sub = [
    "Type with your voice in the app you’re already using.",
    "VOX checks these permissions directly with macOS.",
    "Pick a combination that feels comfortable to hold.",
    "Install one multilingual model to transcribe offline.",
    "Choose an input and watch the level respond as you speak.",
    "Preview a short phrase before you start typing in other apps.",
  ];
  return (
    <div className={"app " + p.theme}>
      <div className="drag" data-tauri-drag-region />
      <aside>
        <Mark />
        {setup ? (
          <>
            <small>GET STARTED</small>
            <nav>
              {steps.map((label, i) => (
                <button
                  key={label}
                  className={i === step ? "selected" : ""}
                  onClick={() => {
                    leave();
                    setStep(i);
                  }}
                >
                  <span className={"num " + (i < step ? "past" : "")}>
                    {i + 1}
                  </span>
                  {label}
                </button>
              ))}
            </nav>
          </>
        ) : (
          <nav>
            {pages.map((name, i) => {
              const Icon = icons[i];
              return (
                <button
                  key={name}
                  className={name === page ? "selected" : ""}
                  onClick={() => {
                    leave();
                    go(name);
                  }}
                >
                  <Icon />
                  {name}
                </button>
              );
            })}
          </nav>
        )}
        <div className="foot">
          <LockKeyhole />
          On-device only
        </div>
      </aside>
      <main>
        <article key={setup ? step : page}>
          {setup ? (
            <>
              <header>
                <h1>{headline[step]}</h1>
                <p>{sub[step]}</p>
              </header>
              {step === 0 && (
                <>
                  <Wave shortcut={p.primary} />
                  <div className="guide">
                    <Row
                      icon={Keyboard}
                      title={
                        p.behavior === "Hold"
                          ? "Hold your shortcut"
                          : "Press your shortcut"
                      }
                      detail={
                        "Place your cursor in a text field, then " +
                        (p.behavior === "Hold" ? "hold " : "press ") +
                        p.primary +
                        "."
                      }
                    />
                    <Row
                      icon={AudioLines}
                      title="Speak naturally"
                      detail="Stable words appear at the cursor while you speak."
                    />
                    <Row
                      icon={Check}
                      title={
                        p.behavior === "Hold"
                          ? "Release to paste"
                          : "Press again to finish"
                      }
                      detail="VOX formats the whole draft and pastes it once at your cursor."
                    />
                  </div>
                </>
              )}
              {step === 1 && <Permissions {...props} />}
              {step === 2 && <Shortcuts {...props} setup />}
              {step === 3 && (
                <>
                  <Language {...props} />
                  <ModelPanel {...props} />
                </>
              )}
              {step >= 4 && (
                <>
                  <MicPanel {...props} practice={step === 5} />
                  <p className="hint">
                    Each test stops after 20 seconds. Test audio stays in
                    memory. Nothing is inserted into other apps.
                  </p>
                </>
              )}
            </>
          ) : (
            <Settings
              {...props}
              page={page}
              go={go}
              setup={() => {
                setStep(0);
                setReview(true);
              }}
            />
          )}
        </article>
        {s.message && (
          <div className="message">
            {s.message}
            <button aria-label="Dismiss" onClick={() => send("dismiss")}>
              <X />
            </button>
          </div>
        )}
        {setup && (
          <footer>
            {step > 0 && (
              <button
                className="ghost"
                onClick={() => {
                  leave();
                  setStep(step - 1);
                }}
              >
                <ArrowLeft />
                Back
              </button>
            )}
            <div className="grow" />
            {step < 5 && (
              <button className="ghost" onClick={finish}>
                Set up later
              </button>
            )}
            <button
              className="primary"
              onClick={() => {
                if (step === 5) finish();
                else {
                  leave();
                  setStep(step + 1);
                }
              }}
            >
              {step === 0
                ? "Get started"
                : step === 5
                  ? "Finish setup"
                  : "Continue"}
              <ArrowRight />
            </button>
          </footer>
        )}
      </main>
    </div>
  );
}
