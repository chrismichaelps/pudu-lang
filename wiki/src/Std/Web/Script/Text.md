---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script/Text.pudu"
fidelity: Active
tags: [module, stdlib, web, script, escaping]
aliases: [Std Web Script Text]
---

# Std.Web.Script.Text

## Purpose and interface

Lexical checks and literal encoding shared by `[[Std Web Script]]` and `[[Std Web Script Runtime]]`. Every name, key, operator and string that reaches emitted JavaScript passes through this module, so a program cannot produce a binding, property or literal that the script engine reads differently from what was written.

Exports:

- Literal encoding: `quote`, `guarded`.
- Name checks: `isIdentifierName`, `isBindingName`, `isPrivateName` (`#name`).
- Operator and encoding checks: `unary`, `update`, `assignment`, `bigInt`, `templateChunk`, `regex`. `regex` escapes `/` outside character classes, writes every `<` as an escape, and refuses raw line ends.
- Member keys: `memberKey`, which emits a bare name for an identifier or a private name and a quoted key otherwise.
- Checked names (return the name or panic): `binding`, `reference`, `dotted`, `operator`, `key`.

Tables: `UNARY`, `UPDATES`, `ASSIGNMENTS`, `REGEX_FLAGS`, `TEMPLATE_ESCAPES`, `RESERVED` (words that cannot name a binding in strict code), `OPERATORS` (the binary operators a `BinOp` may name), `SHORT_ESCAPES` (characters written as a two-character escape), `HEX` (digits by value).

## Algorithm and invariants

- `quote` returns the input unchanged when no character needs escaping, and otherwise writes a double-quoted literal. Backslash, double quote, newline, carriage return and tab use short escapes. Every `<` is written as `\x3C`, so no literal can spell `</script` or `<!--`. Other control characters and U+2028 and U+2029 are written as `\uXXXX`.
- `isBindingName` accepts an identifier name that is not in `RESERVED`. `isIdentifierName` accepts any identifier name, including reserved words, because property names may use them.
- `binding`, `reference`, `dotted`, `operator` and `key` return their input when it is valid. An invalid name is a defect in the program that built the code, so they panic with the role of the name in the message. `key` emits a bare key when the name is an identifier and a quoted key otherwise.
- `guarded` panics when the rendered program contains `</script` or `<!--` in any letter case. `scriptElement` runs every program through it before the element is built.

## Dependencies and consumers

Depends on `Std.Char`, `Std.Set`, and `Std.Option`. `quote` tests for an escape with `Std.Option.isNone`, the language's own presence test. Consumed by `[[Std Web Script]]`, `[[Std Web Script Emit]]`, `[[Std Web Script Page]]`, `[[Std Web Script Runtime]]`, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why check names at render time through a reserved-word table instead of trusting the caller?
  **A:** Scripts run in strict mode, so a binding named `class` or `yield` is a syntax error that only appears in the browser. Checking at render time moves the failure to the build that wrote the name. _Rejected:_ validating names only in the editor, which does not cover generated programs.

- **Q:** Why escape every `<` rather than only the `</script` sequence?
  **A:** A rule that matches one spelling misses others, and the HTML parser reads end tags in any letter case. Writing `<` as `\x3C` is valid inside a string literal and removes the whole class of breakout. _Rejected:_ pattern-matching `</script` case by case.

- **Q:** Why panic on an invalid name instead of returning an error?
  **A:** An invalid name comes from code that is wrong, not from user input, so the panic points at the caller that built it. Returning an error would push a branch into every builder. _Rejected:_ `Result` returns from each name-taking builder.

## Referenced by

[[Std/_MOC]] · [[Std Web Script]] · [[Std Web Script Emit]] · [[Std Web Script Page]] · [[Std Web Script Runtime]] · [[UsesWebStyleScript]] · [[UsesWebScriptPort]]
