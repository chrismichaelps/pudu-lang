// The handle between the editor and the output beneath it, dragged or moved
// with the arrow keys. The output's height is remembered in this browser.

import { SPLIT } from "../config/constants.js";
import { MESSAGES } from "../config/messages.js";
import { readStored, writeStored } from "../dom/nodes.js";

export function bindSplitter({ panes, onResize }) {
  const handle = panes.querySelector(".playground-splitter");
  handle.setAttribute("role", "separator");
  handle.setAttribute("aria-orientation", "horizontal");
  handle.setAttribute("aria-label", MESSAGES.resizePanes);
  handle.setAttribute("aria-valuemin", String(SPLIT.min));
  handle.setAttribute("aria-valuemax", String(SPLIT.max));
  handle.tabIndex = 0;

  function current() {
    return parseFloat(panes.style.getPropertyValue("--output")) || SPLIT.fallback;
  }

  function set(percent, remember) {
    const bounded = Math.max(SPLIT.min, Math.min(SPLIT.max, percent));
    panes.style.setProperty("--output", `${bounded}%`);
    handle.setAttribute("aria-valuenow", String(Math.round(bounded)));
    if (remember) writeStored(SPLIT.storageKey, String(bounded));
    onResize();
  }

  function end(event) {
    if (!handle.hasPointerCapture(event.pointerId)) return;
    handle.releasePointerCapture(event.pointerId);
    document.documentElement.classList.remove("is-resizing");
    set(current(), true);
  }

  handle.addEventListener("pointerdown", (event) => {
    event.preventDefault();
    handle.setPointerCapture(event.pointerId);
    document.documentElement.classList.add("is-resizing");
  });
  handle.addEventListener("pointermove", (event) => {
    if (!handle.hasPointerCapture(event.pointerId)) return;
    const box = panes.getBoundingClientRect();
    set(((box.bottom - event.clientY) / box.height) * 100, false);
  });
  handle.addEventListener("pointerup", end);
  handle.addEventListener("pointercancel", end);
  handle.addEventListener("keydown", (event) => {
    const step = { ArrowUp: SPLIT.step, ArrowDown: -SPLIT.step }[event.key];
    if (!step) return;
    event.preventDefault();
    set(current() + step, true);
  });

  set(Number(readStored(SPLIT.storageKey)) || SPLIT.fallback, false);
}
