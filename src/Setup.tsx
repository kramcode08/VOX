import {
  ArrowRight,
  Command,
  Download,
  FolderOpen,
  Headphones,
  Keyboard,
  Mic,
} from "lucide-react";
import { models } from "./state";
import { Row, Select, Badge, type Panel } from "./Controls";

export function Permissions({ s, send }: Panel) {
  return (
    <>
      <section>
        {(
          [
            [
              "Microphone",
              "Capture audio only during dictation or a test.",
              s.mic === "Allowed",
              "mic",
              Mic,
            ],
            [
              "Accessibility",
              "Insert text at a verified caret in other apps.",
              s.ax,
              "ax",
              Command,
            ],
            [
              "Shortcut access",
              "Listen for your keys while VOX is in the background.",
              s.tap,
              "keys",
              Keyboard,
            ],
          ] as const
        ).map(([name, desc, on, id, icon]) => (
          <Row key={id} title={name} detail={desc} icon={icon}>
            {on ? (
              <Badge yes text="Enabled" />
            ) : (
              <button onClick={() => send(id)}>
                {id === "mic" && s.mic === "Not requested" ? "Allow" : "Set up"}
                <ArrowRight />
              </button>
            )}
          </Row>
        ))}
      </section>
      <p className="hint">
        In Privacy &amp; Security, enable VOX under Accessibility and, if
        needed, Input Monitoring. Reopen VOX if access doesn’t refresh.
      </p>
    </>
  );
}
export function ModelPanel({ s, save, send }: Panel) {
  const [id, title, mb, detail] = models.find((m) => m[0] === s.prefs.model)!;
  const installed = s.ready.includes(id);
  return (
    <>
      <section>
        <Row title="Local model" detail={detail}>
          <Select
            label="Local model"
            value={id}
            options={models.map((m) => [m[0], m[1] + " · " + m[2]])}
            change={(model) => !s.loading && save({ model })}
          />
        </Row>
        <Row
          title={
            installed ? title + " is verified" : "Install " + title + " · " + mb
          }
          detail={
            installed
              ? "Available offline on this Mac."
              : "Choose an official file or download it from Hugging Face."
          }
        >
          {installed ? (
            <Badge yes text="Ready" />
          ) : s.loading ? (
            <button onClick={() => send("cancelDownload")}>Cancel</button>
          ) : (
            <>
              <button onClick={() => send("import")}>
                <FolderOpen />
                Import
              </button>
              <button className="primary" onClick={() => send("download")}>
                <Download />
                Download
              </button>
            </>
          )}
        </Row>
        {s.loading && <progress value={s.progress || undefined} max="1" />}
      </section>
      <p className="hint">
        {s.modelStatus ||
          "Use ggml-" +
            id +
            ".bin. Allow twice the model size for installation. Models are checked with SHA-256."}
      </p>
    </>
  );
}
export function Shortcuts({
  s,
  save,
  send,
  setup = false,
}: Panel & { setup?: boolean }) {
  const p = s.prefs;
  function binding(key: "primary" | "alternate" | "cancel", label: string) {
    const value = p[key],
      choices =
        key === "cancel"
          ? ["Escape"]
          : [
              "Fn",
              "Right Option",
              "Right Command",
              ...(key === "alternate" ? ["Off"] : []),
            ];
    const custom = !choices.includes(value);
    const change = (v: string) => {
      if (key === "primary" && v === p.alternate)
        save({ primary: v, alternate: p.primary });
      else if (key === "alternate" && v === p.primary && p.alternate !== "Off")
        save({ primary: p.alternate, alternate: v });
      else save({ [key]: v });
    };
    return (
      <Row title={label}>
        <Select
          label={label}
          value={custom ? "Custom" : value}
          change={(v) =>
            change(
              v === "Custom"
                ? ["⌃⌥V", "⌃⌥B", "⌃⌥K", "⌃⌥G"].find(
                    (c) => ![p.primary, p.alternate, p.cancel].includes(c),
                  ) || "⌃⌥X"
                : v,
            )
          }
          options={[...choices, "Custom"]}
        />
        {custom && (
          <>
            <Select
              label="Modifiers"
              value={value.slice(0, 2)}
              options={["⌃⌥", "⌃⇧", "⌘⇧", "⌃⌘"]}
              change={(v) => change(v + value.slice(2))}
            />
            <Select
              label="Letter"
              value={value.slice(2)}
              options={[..."ABCDEFGHIJKLMNOPQRSTUVWXYZ", "Space"]}
              change={(v) => change(value.slice(0, 2) + v)}
            />
          </>
        )}
      </Row>
    );
  }
  return (
    <>
      <section>
        {binding("primary", "Primary shortcut")}
        {binding("alternate", "Alternative")}
        {!setup && binding("cancel", "Cancel dictation")}
        <Row title="Activation">
          <Select
            label="Activation"
            value={p.behavior}
            options={["Hold", "Toggle"]}
            change={(behavior) => save({ behavior })}
          />
        </Row>
        <Row
          icon={Keyboard}
          title={
            s.testing
              ? s.testResult || "Press your shortcut now"
              : "Check shortcut"
          }
          detail={
            s.tap
              ? "Test without using the microphone."
              : "Allow keyboard access first."
          }
        >
          <button disabled={!s.tap} onClick={() => send("test")}>
            {s.testing ? "End test" : "Test shortcut"}
          </button>
        </Row>
      </section>
      <p className="hint">
        In System Settings → Keyboard, set Globe to “Do Nothing”. If Fn isn’t
        detected, try Right Option. VOX listens passively. Other apps may also
        use these keys. Custom keys use US positions.
      </p>
    </>
  );
}
export function Language({ s, save }: Panel) {
  return (
    <section>
      <Row title="Spoken language" detail="Both modes type in Roman letters.">
        <Select
          label="Spoken language"
          value={s.prefs.language}
          options={["Hinglish", "English"]}
          change={(language) =>
            save({ language: language === "English" ? "English" : "Hinglish" })
          }
        />
      </Row>
    </section>
  );
}
export function MicPanel({
  s,
  save,
  send,
  practice = false,
}: Panel & { practice?: boolean }) {
  const device = s.prefs.device;
  return (
    <section>
      {!practice && (
        <Row title="Audio input" icon={Headphones}>
          <Select
            label="Audio input"
            value={device}
            options={[
              ["", "System default"],
              ...s.devices.map((d) => [d.id, d.name]),
              ...(device && !s.devices.some((d) => d.id === device)
                ? [[device, "Disconnected"]]
                : []),
            ]}
            change={(device) => save({ device })}
          />
        </Row>
      )}
      <Row
        icon={Mic}
        title={
          s.ending
            ? "Finishing…"
            : s.active
              ? "Listening"
              : s.busy
                ? "Starting…"
                : practice
                  ? "Live preview"
                  : "Microphone test"
        }
        detail={
          practice
            ? "Read a sentence aloud. Check the floating preview."
            : "Speak to check the input level."
        }
      >
        <button
          className={s.busy ? "" : "primary"}
          disabled={s.ending}
          onClick={() =>
            send(s.busy ? "stop" : practice ? "practice" : "meter")
          }
        >
          {s.busy ? "Stop test" : "Start test"}
        </button>
      </Row>
      <div className="meter">
        {Array.from({ length: 50 }, (_, i) => (
          <i key={i} className={i < 50 * s.level ? "lit" : ""} />
        ))}
      </div>
    </section>
  );
}
