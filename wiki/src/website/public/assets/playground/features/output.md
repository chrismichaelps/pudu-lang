---
type: module
path: "@root/website/public/assets/playground/features/output.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features, output]
aliases: [Playground Output]
---

# Playground Output

## Purpose and interface

- `createOutput(panel, { onJump, onToggle })`: returns the output controller with `status(kind, text)`, `outcome(answer)`,
  `close()`, and `busy(on)`.
- `statusClass(answer)`: the status class of an answer, by its outcome and exit status.

The panel holds a `.playground-printed` region. `show` replaces its children, resets its scroll to the top, and opens the
panel when it was hidden; `onToggle` runs whenever the panel opens or closes, so the editor can re-measure. The close button
in the panel hides it.

For a finished or timed-out run the panel shows the standard output and standard error streams, or a fixed message when both
are empty. The answer's meaning, when present, comes first after the streams, and the headline or refusal reason closes the
panel. Each place a diagnostic names, such as `Main.pudu:4:7`, is a button that calls `onJump` with the zero-based line and
character, which moves the caret there.

## Algorithm

`statusClass` returns `is-ok` for a finished run with exit status zero and for a formatting answer, `is-failed` for a non-zero
exit or a timeout, and `is-refused` for any other outcome. `busy(on)` sets or clears `aria-busy` on the panel.

## Negative Logic (Prohibited Paths)

- Stream text is never parsed as markup; it is placed as text, with only the diagnostic places made into buttons.
- A refused or formatted answer shows no streams.

## Grill Log

- **Q:** Why do the nodes match the server-rendered form response? **A:** An answer shown in place and an answer from a
  posted form should read the same, so a reader sees no difference between the two paths.
- **Q:** Why does the panel reset its scroll on every answer? **A:** A new answer starts at its headline, not wherever the
  previous output was left.

## Referenced by

website/public/assets/playground/features/run · website/public/assets/playground/config/constants
