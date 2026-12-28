// The output panel under the editor: what a run printed, and how it ended. It
// opens when there is something to show, and stays until it is closed.
//
// The nodes mirror `View.Playground.outcomeNodes`, so an answer shown in place
// and an answer to a form post look the same.

import { OUTCOME, PLACE_PATTERN } from "../config/constants.js";
import { MESSAGES } from "../config/messages.js";
import { element, paragraph } from "../dom/nodes.js";

export function createOutput(panel, { onJump, onToggle }) {
  const printed = panel.querySelector(".playground-printed");

  function toggle(open) {
    if (panel.hidden !== open) return;
    panel.hidden = !open;
    onToggle();
  }

  function show(nodes) {
    printed.replaceChildren(...nodes);
    printed.scrollTop = 0;
    toggle(true);
  }

  panel.querySelector(".playground-close").addEventListener("click", () => toggle(false));

  return {
    status: (kind, text) => show([paragraph(`playground-status ${kind}`, text)]),
    outcome: (answer) => show(outcomeNodes(answer, onJump)),
    close: () => toggle(false),
    busy(on) {
      if (on) panel.setAttribute("aria-busy", "true");
      else panel.removeAttribute("aria-busy");
    },
  };
}

// Mirrors `View.Playground.statusClass`.
export function statusClass(answer) {
  if (answer.outcome === OUTCOME.finished) return answer.status === 0 ? "is-ok" : "is-failed";
  if (answer.outcome === OUTCOME.timedOut) return "is-failed";
  if (answer.outcome === OUTCOME.formatted) return "is-ok";
  return "is-refused";
}

function outcomeNodes(answer, onJump) {
  const nodes = [];
  if (answer.outcome === OUTCOME.finished || answer.outcome === OUTCOME.timedOut) {
    const { output = "", errors = "" } = answer;
    if (output) nodes.push(stream("playground-stream", MESSAGES.standardOutput, output, onJump));
    if (errors) nodes.push(stream("playground-stream is-errors", MESSAGES.standardError, errors, onJump));
    if (!output && !errors) nodes.push(paragraph("playground-empty", MESSAGES.printedNothing));
  }
  if (answer.meaning) nodes.push(paragraph("playground-meaning", String(answer.meaning)));
  nodes.push(paragraph(`playground-status ${statusClass(answer)}`, String(answer.headline || answer.reason || "")));
  return nodes;
}

// A stream, with each place a diagnostic names — `Main.pudu:4:7` — made a
// button that puts the caret there.
function stream(className, label, text, onJump) {
  const pre = element("pre", className);
  pre.setAttribute("aria-label", label);
  const code = element("code");
  let at = 0;
  for (const found of text.matchAll(PLACE_PATTERN)) {
    code.append(text.slice(at, found.index), jumpButton(found, onJump));
    at = found.index + found[0].length;
  }
  code.append(text.slice(at));
  pre.appendChild(code);
  return pre;
}

function jumpButton(found, onJump) {
  const button = element("button", "playground-jump", found[0]);
  button.type = "button";
  const line = Number(found[2]) - 1;
  const character = Number(found[3]) - 1;
  button.addEventListener("click", () => onJump({ line, character }));
  return button;
}
