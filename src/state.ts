import { invoke } from "@tauri-apps/api/core";
import { useEffect, useState } from "react";

export const pages = [
  "Overview",
  "General",
  "Shortcuts",
  "Language",
  "Transcription",
  "Dictionary",
  "Privacy",
  "About",
] as const;
export type Page = (typeof pages)[number];
export type Entry = { spoken: string; written: string };
export type Prefs = {
  complete: boolean;
  background: boolean;
  hud: boolean;
  automaticLists?: boolean;
  sound: boolean;
  theme: string;
  primary: string;
  alternate: string;
  cancel: string;
  behavior: string;
  language: "English" | "Hinglish";
  model: string;
  device: string;
  mode: string;
  dictionary: Entry[];
};
export type State = {
  prefs: Prefs;
  mic: string;
  ax: boolean;
  tap: boolean;
  devices: { id: string; name: string }[];
  testing: boolean;
  positioning: boolean;
  testResult: string;
  ready: string[];
  loading: boolean;
  progress: number;
  modelStatus: string;
  message: string;
  navigate: Page | "";
  login: boolean;
  active: boolean;
  busy: boolean;
  level: number;
  ending: boolean;
};
export const models = [
  ["tiny", "Tiny", "78 MB", "Fastest, with lower accuracy"],
  ["base", "Base", "148 MB", "A lightweight starting point"],
  ["small", "Small", "488 MB", "More detail, higher processing cost"],
  [
    "large-v3-turbo-q8_0",
    "Turbo",
    "874 MB",
    "Best suited to multilingual speech on faster Macs",
  ],
];
export const modes: Record<string, string> = {
  Raw: "Keep the words and punctuation from the speech model.",
  Clean: "Trim common fillers and obvious repeats such as “the the”.",
  Professional: "Expand common contractions and polish brief English requests.",
  Casual: "Use conversational contractions and keep mixed-language phrasing.",
  Developer: "Recognize technical terms and spoken symbols like “open paren”.",
};
export function useNative() {
  const [s, setState] = useState<State>();
  const [page, go] = useState<Page>("Overview");
  const [fault, setFault] = useState(false);
  async function run(action = "state", prefs?: Prefs) {
    try {
      const result = await invoke<string>("native", {
        request: JSON.stringify({ action, prefs }),
      });
      const snapshot: State = JSON.parse(result);
      if (!snapshot.prefs) throw Error();
      setState(snapshot);
      if (snapshot.navigate) go(snapshot.navigate);
      setFault(false);
    } catch {
      setFault(true);
    }
  }
  useEffect(() => {
    let live = true,
      timer: number;
    async function poll() {
      if (!document.hidden) await run();
      if (live) timer = window.setTimeout(poll, s?.busy ? 90 : 1100);
    }
    const update = () => {
      if (!document.hidden) void run();
    };
    window.addEventListener("focus", update);
    void poll();
    return () => {
      live = false;
      window.clearTimeout(timer);
      window.removeEventListener("focus", update);
    };
  }, [s?.busy]);
  return { s, page, go, run, fault };
}
