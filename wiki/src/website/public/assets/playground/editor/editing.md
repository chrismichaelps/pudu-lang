---
type: module
path: "@root/website/public/assets/playground/editor/editing.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, editor]
aliases: [Playground Editing]
---

# Playground Editing

## Purpose and interface

- `createEditing({ source, geometry, onMoved })`: returns the editing operations for the playground's text area:
  `insert`, `replaceRange`, `replaceAll`, `moveCaret`, `newline`, `typeCharacter`, `removePair`, `indent`, `outdent`,
  `toggleComment`, and `intent()`.

Brackets and quotes are typed in pairs, and typing a closer that stands at the caret steps over it. A `}` typed on a
line holding only indentation removes one indent level. Enter after an opening bracket adds an indent level, and when
the next character closes the bracket, it places the caret on a new indented line between them. Backspace between an
empty pair removes both halves. Tab and Shift+Tab indent and outdent; over a multi-line selection they act on every
selected line. Comment toggling adds or removes `// ` on the selected lines and leaves blank lines alone.

## Algorithm

Every change is made through the browser's text insertion command, which the browser records for undo. Where that
command is unavailable, the text is set directly and an input event is dispatched. `intent` holds the character the
reader typed while the editor makes a change, so the input handler can tell an editor change from typing.

## Negative Logic (Prohibited Paths)

- The value of the text area is never assigned directly for an edit, because that would erase the undo history.
- Quotes are not paired after a word character or inside a comment or string, since a quote there closes a string.

## Grill Log

- **Q:** Why are brackets not paired inside a string or comment? **A:** Inside those the bracket is text; pairing it
  would insert a closer the program does not need.
- **Q:** Why is `replaceAll` a single change? **A:** Undo must take back a whole reset or formatted program in one step;
  the single insertion records as one undo entry.

## Referenced by

website/public/assets/playground/editor/keys · website/public/assets/playground/features/run
