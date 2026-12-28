// How the editor is set: whether lines are numbered, and how large its text
// is. The choice is kept in this browser.

import { DEFAULT_SETTINGS, LINE_RATIO, LINES_CLASS, SETTINGS_KEY } from "../config/constants.js";
import { readStored, writeStored } from "../dom/nodes.js";

export function bindSettings({ form, onResize }) {
  const dialog = document.getElementById("playground-settings-dialog");
  const lines = dialog.querySelector("input[name=lines]");
  const size = dialog.querySelector("select[name=size]");

  function apply({ lines: numbered, size: pixels }) {
    lines.checked = numbered;
    size.value = String(pixels);
    form.classList.toggle(LINES_CLASS, numbered);
    form.style.setProperty("--editor-size", `${pixels}px`);
    form.style.setProperty("--editor-line", `${Math.round(pixels * LINE_RATIO)}px`);
    onResize();
  }

  function keep(settings) {
    writeStored(SETTINGS_KEY, JSON.stringify(settings));
    apply(settings);
  }

  const chosen = () => keep({ lines: lines.checked, size: Number(size.value) });
  lines.addEventListener("change", chosen);
  size.addEventListener("change", chosen);
  dialog.querySelector(".playground-default").addEventListener("click", () => keep(DEFAULT_SETTINGS));
  document.getElementById("playground-settings").addEventListener("click", () => dialog.showModal());
  apply(stored());
}

// What an earlier visit kept, with a default for anything missing.
function stored() {
  try {
    const { lines, size } = JSON.parse(readStored(SETTINGS_KEY)) ?? {};
    return {
      lines: typeof lines === "boolean" ? lines : DEFAULT_SETTINGS.lines,
      size: Number.isInteger(size) ? size : DEFAULT_SETTINGS.size,
    };
  } catch {
    return DEFAULT_SETTINGS;
  }
}
