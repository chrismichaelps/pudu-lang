// The search dialog. The field keeps the focus while the arrows move through
// the matches the worker lists. Without this script the form it wraps still
// searches.

import { DIALOG_SELECTOR, OPENER_SELECTOR, OPTION_SELECTOR, UNAVAILABLE, WORKER_URL } from "./constants.js";

const dialog = document.querySelector(DIALOG_SELECTOR);
if (dialog?.showModal) bind(dialog);

function bind(dialog) {
  const field = dialog.querySelector("input[name=q]");
  const answer = dialog.querySelector(".finder-answer");
  const start = dialog.querySelector(".finder-start");
  let worker = null;
  let turn = 0;
  let active = -1;

  // The program and its index are fetched when a reader reaches for the
  // search, not before.
  function load() {
    if (worker) return;
    worker = new Worker(WORKER_URL, { type: "module" });
    worker.addEventListener("message", ({ data }) => { if (data.turn === turn) show(data.markup); });
    worker.addEventListener("error", () => show(""));
  }

  const options = () => [...answer.querySelectorAll(OPTION_SELECTOR)];

  function choose(index, follow = true) {
    const listed = options();
    active = listed.length === 0 ? -1 : (index + listed.length) % listed.length;
    listed.forEach((option, at) => option.setAttribute("aria-selected", String(at === active)));
    if (active < 0) {
      field.removeAttribute("aria-activedescendant");
      return;
    }
    field.setAttribute("aria-activedescendant", listed[active].id);
    if (follow) listed[active].scrollIntoView({ block: "nearest" });
  }

  function show(markup) {
    answer.innerHTML = markup || UNAVAILABLE;
    answer.hidden = false;
    answer.scrollTop = 0;
    start.hidden = true;
    field.setAttribute("aria-expanded", String(options().length > 0));
    choose(0);
  }

  function clear() {
    turn += 1;
    active = -1;
    answer.hidden = true;
    start.hidden = false;
    field.setAttribute("aria-expanded", "false");
    field.removeAttribute("aria-activedescendant");
  }

  function ask() {
    const query = field.value.trim();
    if (query === "") return clear();
    turn += 1;
    worker.postMessage({ turn, query });
  }

  function open() {
    if (dialog.open) return;
    load();
    dialog.showModal();
    field.select();
  }

  for (const opener of document.querySelectorAll(OPENER_SELECTOR)) {
    opener.addEventListener("pointerenter", load, { once: true });
    opener.addEventListener("click", (event) => {
      if (event.metaKey || event.ctrlKey || event.shiftKey) return;
      event.preventDefault();
      open();
    });
  }

  field.addEventListener("input", ask);
  field.addEventListener("keydown", (event) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    if (step && options().length > 0) {
      event.preventDefault();
      choose(active + step);
    } else if (event.key === "Enter" && active >= 0 && !answer.hidden) {
      event.preventDefault();
      options()[active].click();
    }
  });

  start.addEventListener("click", (event) => {
    const suggested = event.target.closest("[data-query]");
    if (!suggested || event.metaKey || event.ctrlKey) return;
    event.preventDefault();
    field.value = suggested.dataset.query;
    field.focus();
    ask();
  });

  answer.addEventListener("pointermove", ({ target }) => {
    const at = options().indexOf(target.closest(OPTION_SELECTOR));
    if (at >= 0 && at !== active) choose(at, false);
  });
  answer.addEventListener("click", ({ target }) => { if (target.closest("a")) dialog.close(); });

  dialog.querySelector(".finder-close").addEventListener("click", () => dialog.close());
  dialog.addEventListener("click", ({ target }) => { if (target === dialog) dialog.close(); });
  // A search field takes the first Escape to empty itself.
  dialog.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    event.preventDefault();
    dialog.close();
  });

  document.addEventListener("keydown", (event) => {
    const typing = event.target.closest?.("input, textarea, select, [contenteditable]");
    const plain = !event.metaKey && !event.ctrlKey && !event.altKey;
    const called = (event.key === "k" && (event.metaKey || event.ctrlKey)) || (event.key === "/" && plain && !typing);
    if (!called || event.defaultPrevented) return;
    event.preventDefault();
    open();
  });
}
