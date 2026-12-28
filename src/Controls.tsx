import { type ReactNode } from "react";
import { Globe, type LucideIcon } from "lucide-react";
import { type Prefs, type State } from "./state";

export function Mark() {
  return (
    <div className="brand">
      <span className="mark">
        {[10, 18, 26, 18, 10].map((h, i) => (
          <i key={i} style={{ height: h }} />
        ))}
      </span>
      VOX
    </div>
  );
}
export function Row({
  title,
  detail,
  children,
  icon: Icon,
}: {
  title: string;
  detail?: string;
  children?: ReactNode;
  icon?: LucideIcon;
}) {
  return (
    <div className="row">
      {Icon && <Icon size={19} />}
      <div className="label">
        <strong>{title}</strong>
        {detail && <p>{detail}</p>}
      </div>
      {children}
    </div>
  );
}
export function Select({
  value,
  options,
  change,
  label,
}: {
  value: string;
  options: (string | string[])[];
  change: (v: string) => void;
  label: string;
}) {
  return (
    <select
      aria-label={label}
      value={value}
      onChange={(e) => change(e.target.value)}
    >
      {options.map((o) =>
        typeof o === "string" ? (
          <option key={o}>{o}</option>
        ) : (
          <option key={o[0]} value={o[0]}>
            {o[1]}
          </option>
        ),
      )}
    </select>
  );
}
export function Toggle({
  on,
  change,
  label,
}: {
  on: boolean;
  change: () => void;
  label: string;
}) {
  return (
    <button
      aria-label={label}
      role="switch"
      aria-checked={on}
      onClick={change}
      className={"switch " + (on ? "on" : "")}
    >
      <i />
    </button>
  );
}
export function Wave({ shortcut }: { shortcut: string }) {
  return (
    <div className="illustration" aria-hidden="true">
      <div className="waves">
        {Array.from({ length: 115 }, (_, i) => {
          const x = Math.abs(i - 57);
          const amp =
            8 +
            96 * Math.exp(-((x - 18) ** 2) / 32) +
            46 * Math.exp(-((x - 32) ** 2) / 50) +
            23 * Math.exp(-((x - 43) ** 2) / 50);
          return (
            <i
              key={i}
              style={{
                height:
                  amp *
                  (0.45 +
                    0.5 * Math.abs(Math.sin(i * 31.72)) +
                    0.22 * Math.cos(i * 0.65)),
                opacity: Math.max(0.08, 1 - x / 60 + 0.18),
                animationDelay: (i % 15) * -0.19 + "s",
              }}
            />
          );
        })}
      </div>
      <div className="keycap">
        {shortcut === "Fn" ? (
          <>
            <Globe size={26} />
            <b>fn</b>
          </>
        ) : (
          <b>{shortcut}</b>
        )}
      </div>
    </div>
  );
}
export function Badge({ yes, text }: { yes: boolean; text: string }) {
  return (
    <span className={"badge " + (yes ? "positive" : "")}>
      <i />
      {text}
    </span>
  );
}
export type Send = (id: string) => void;
export type Save = (p: Partial<Prefs>) => void;
export type Panel = { s: State; send: Send; save: Save };
