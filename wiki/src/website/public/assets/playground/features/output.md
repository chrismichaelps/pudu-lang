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

- `createOutput(pane, { onJump })`: returns the output pane controller with `status`, `outcome`, `reset`, `reveal`, and `busy`.
- `statusClass(answer)`: the status class of an answer, by its outcome and exit status.

The pane shows a headline, an optional meaning, and for a finished or timed-out run the standard output and standard
error streams. Each place a diagnostic names, such as `Main.pudu:4:7`, is a button that moves the caret there.

## Algorithm

`statusClass` returns a success class for a finished run with exit status zero, a failure class for a non-zero exit or a
timeout, and a success class for a formatting answer; any other outcome is shown as refused. When the run printed nothing,
a fixed message says so. The pane is scrolled to the top on each new answer. `reveal` brings the pane into view when it
starts below the window, which is the case under the editor on a narrow screen.

## Negative Logic (Prohibited Paths)

- Stream text is never parsed as markup; it is placed as text, with only the diagnostic places made into buttons.
- `reveal` does not scroll when the pane is already on screen.

## Grill Log

- **Q:** Why do the nodes match the server-rendered form response? **A:** An answer shown in place and an answer from a
  posted form should read the same, so a reader sees no difference between the two paths.
- **Q:** Why is reduced motion respected in `reveal`? **A:** A reader who asked for reduced motion gets an immediate scroll
  rather than an animated one.

## Referenced by

website/public/assets/playground/features/run · website/public/assets/playground/config/constants
