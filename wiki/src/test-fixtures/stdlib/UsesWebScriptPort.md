---
type: module
path: "@root/test-fixtures/stdlib/UsesWebScriptPort.pudu"
fidelity: Active
tags: [module, test-fixture, stdlib, web, script]
aliases: [UsesWebScriptPort]
---

# UsesWebScriptPort

## Purpose and interface

Port fixture for `[[Std Web Script]]`. It rebuilds the client script of a real component library page (form submit branches, table filter, column toggle and color mode) as a typed `Std.Web.Script` program, rather than as a raw JavaScript string, and checks the rendered output against fragments of the original behavior.

The fixture imports `Std.Web.Script` as `Js` and `Std.Web.Script.Tree` as `T`. Its `demo` builds the page behavior and `mode` builds the preview frame's color mode. It prints both programs and `WEB_SCRIPT_PORT_OK`.

## Algorithm and invariants

1. `demo` builds three top-level listeners on `document`: `submit` (with branches for each form kind, each ending in a return), `input` (table filter with `closest` containment), and `change` (column visibility by input position).
2. `mode` reads the parent document's `data-theme`, falls back to `prefers-color-scheme`, and sets `data-mode` on the frame's root.
3. `check` panics with a `FAIL:` message on a mismatch, so a changed fragment stops the run rather than passing silently.
4. Port equivalence: the rendered output was run side by side with the original script against the same recording DOM stub. Both produced identical effects in all 12 scenarios, and the emitted JavaScript parses.
5. Flat style: the port is written with one named function per branch (confirmation, suggestion, prompt, postBubble, saveButton, onSubmit, onFilter, onColumns, mode). Each function returns a flat step list built from the dotted-path builders, so no branch nests inside another. The port still produced identical effects to the original in all 12 scenarios.

## Resolved Grill Log

- **Q:** Why port a real page script rather than write synthetic examples?
  **A:** A real script exercises the branch shapes, delegated events and attribute updates that the emitter must get right, and the original provides an oracle. Synthetic examples would show the constructors work and miss the combinations a page uses. _Rejected:_ synthetic snippets as the only evidence.

- **Q:** Why compare effects in a DOM stub instead of comparing text?
  **A:** The rendered text differs from the original by design (typed constructors, parenthesized operators), so text equality is the wrong test. Running both against the same recorded DOM operations checks that the behavior matches. _Rejected:_ comparing normalized source text.

- **Q:** Why does `check` panic rather than return a flag?
  **A:** The fixture is a test program; a failed assertion must stop the run with a nonzero exit and a message. _Rejected:_ printing a failure and continuing.

## Referenced by

[[Std Web Script]] · [[Std Web Script Tree]] · [[Std Web Script Emit]] · [[Std Web Script Page]] · [[UsesWebStyleScript]]
