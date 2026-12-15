---
type: module
path: "@root/website/public/assets/playground/editor/keys.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, editor]
aliases: [Playground Keys]
---

# Playground Keys

## Purpose and interface

- `bindKeys({ source, assist, editing, act })`: binds the keydown handler of the text area.

Order of handling: first the editor assist, which may consume the key; then the playground commands; then the editing
that keeps a program's shape. Control or Meta with Enter runs the program. Control or Meta with S, or Shift with Alt
and F, formats it. Control or Meta with slash toggles comments. Tab indents and Shift+Tab outdents.

## Algorithm

Escape sets a flag. If the next key is Tab, it is not consumed, so focus leaves the editor through the browser's normal
order; any other key clears the flag. Single printable characters go to the bracket and quote handling, Enter goes to the
newline handling, and Backspace goes to the pair removal. Keys with Control, Meta, or Alt are left for the browser unless a
command claims them.

## Negative Logic (Prohibited Paths)

- No key is handled while the input is composing text.

## Grill Log

- **Q:** Why does Escape followed by Tab leave the editor? **A:** Tab indents, so a keyboard user would otherwise be trapped
  in the editor; the escape gives a way out without a mouse.
- **Q:** Why does assist see the key first? **A:** A completion list open at the caret must take Enter or Tab before the
  editor's own handling does.

## Referenced by

website/public/assets/playground/editor/editing
