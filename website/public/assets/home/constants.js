// The states and words of the home page's editor.

export const FORM_SELECTOR = ".try-form";
export const TAB_SELECTOR = ".try-tabs a[data-source]";
export const PAINTED_CLASS = "is-painted";

export const STATE = Object.freeze({ idle: "idle", running: "running", shown: "shown", failed: "failed" });

export const RUN_TIMEOUT_MS = 40000;

export const WORDS = Object.freeze({
  running: "Running…",
  silent: "The program printed nothing.",
  failed: "The program could not be run just now. Try again in a moment.",
});
