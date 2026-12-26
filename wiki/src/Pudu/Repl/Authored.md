---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Authored.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: LOW
coupling: 2.0
interface_stability: 0.8
tags: [module, small]
aliases: [Repl Authored]
---

# Repl Authored

## Purpose

Read a prompt template as its source writes it. Checking a session replaces a template with the form it makes, so the checked tree no longer shows what the reader typed. `:info` and `:browse` answer from the text, so a template is shown as it was written.

## Interface

### Signatures

```haskell
authoredTemplate :: Source -> Text -> [Text]
authoredTemplateNames :: Source -> [Text]
```

### Behaviour

- `authoredTemplate` returns the lines of the declaration with the given name, cut from the source at the declaration's span and without trailing blank space.
- `authoredTemplateNames` lists the names of the template declarations in the source in the order they are written.
- Both read a recovering parse of the source, so a template is found in a text that has other errors.

## Grill Log

- **Q:** Why read templates from the text rather than from the checked tree? **A:** Checking replaces a template with what it makes, so the tree shows a form the reader did not write. _Rationale:_ `:info` must show what was typed, and the text is the only record of that. _Rejected:_ printing the checked template, which would show a different declaration.
- **Q:** Why look only at the session's own text and reachable modules for `:info`? **A:** A plain name answers from the session's own declarations, and a qualified name from the module it names. A template in an unreachable module is not something the session can write. _Rationale:_ the answer must describe what the reader can call. _Rejected:_ searching every loaded text.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Repl Lookup]] · [[Repl Session]] · [[Repl Answer]]
