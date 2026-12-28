// The home page's editor: paints the program as it is typed, swaps in an
// example, and shows what a run printed under it. Without this script the
// form posts to the playground.

import { ACTION, OUTCOME } from "../playground/config/constants.js";
import { element, paragraph } from "../playground/dom/nodes.js";
import { postJson } from "../playground/net/request.js";
import { colour } from "../playground/text/syntax.js";
import { FORM_SELECTOR, PAINTED_CLASS, RUN_TIMEOUT_MS, STATE, TAB_SELECTOR, WORDS } from "./constants.js";

// What the output holds in each state.
const VIEWS = Object.freeze({
  [STATE.idle]: () => [],
  [STATE.running]: () => [paragraph("try-status", WORDS.running)],
  [STATE.shown]: (answer) => outcome(answer),
  [STATE.failed]: () => [paragraph("try-status", WORDS.failed)],
});

// The outcomes of a program that did run, so that printing nothing is news.
const RAN = new Set([OUTCOME.finished, OUTCOME.timedOut]);

const form = document.querySelector(FORM_SELECTOR);
if (form) bind(form);

function bind(form) {
  const source = form.querySelector(".try-source");
  const painted = form.querySelector(".try-highlight");
  const output = form.querySelector(".try-output");
  const run = form.querySelector("button[name=action]");
  const tabs = [...form.querySelectorAll(TAB_SELECTOR)];
  let asked = null;

  function enter(state, answer) {
    run.disabled = state === STATE.running;
    output.setAttribute("aria-busy", String(run.disabled));
    output.replaceChildren(...VIEWS[state](answer));
    output.scrollTop = 0;
  }

  function follow() {
    painted.scrollTop = source.scrollTop;
    painted.scrollLeft = source.scrollLeft;
  }

  function paint() {
    // A last empty line has no height of its own without a character on it.
    painted.firstElementChild.innerHTML = `${colour(source.value)}\n `;
    follow();
  }

  function open(tab) {
    asked?.abort();
    asked = null;
    for (const other of tabs) other.toggleAttribute("aria-current", false);
    tab.setAttribute("aria-current", "true");
    source.value = tab.dataset.source;
    source.scrollTo(0, 0);
    paint();
    enter(STATE.idle);
  }

  async function start() {
    const turn = new AbortController();
    asked = turn;
    enter(STATE.running);
    try {
      const body = { source: source.value, action: ACTION.run };
      const { answer } = await postJson(form.dataset.run, body, { timeoutMs: RUN_TIMEOUT_MS, cancel: turn.signal });
      if (asked === turn) enter(answer.headline || answer.reason ? STATE.shown : STATE.failed, answer);
    } catch {
      if (asked === turn) enter(STATE.failed);
    }
  }

  source.addEventListener("input", paint);
  source.addEventListener("scroll", follow, { passive: true });
  source.addEventListener("keydown", (event) => {
    if (event.key !== "Enter" || !(event.metaKey || event.ctrlKey)) return;
    event.preventDefault();
    if (!run.disabled) form.requestSubmit(run);
  });
  form.addEventListener("submit", (event) => {
    if (event.submitter !== run) return;
    event.preventDefault();
    start();
  });
  for (const tab of tabs) {
    tab.addEventListener("click", (event) => {
      if (event.metaKey || event.ctrlKey || event.shiftKey) return;
      event.preventDefault();
      open(tab);
    });
  }
  form.classList.add(PAINTED_CLASS);
  paint();
}

// What was printed, then what was reported, then how the run ended.
function outcome({ outcome: ended, output = "", errors = "", headline, reason }) {
  const streams = [["", output], ["try-errors", errors]].filter(([, text]) => text);
  const printed = streams.map(([className, text]) => element("pre", className, text));
  const silent = RAN.has(ended) && printed.length === 0 ? [paragraph("", WORDS.silent)] : [];
  return [...printed, ...silent, paragraph("try-status", String(headline || reason))];
}
