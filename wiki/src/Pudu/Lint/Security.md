---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lint/Security.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, tooling, lint, security]
aliases: [Pudu Lint Security]
---

# Pudu Lint Security

## Purpose and interface

Report two security concerns that need only the syntax tree: a secret written into source
(`W7102`, secret-literal) and an `unsafe` grant that names no capability (`W7103`, blanket-unsafe).
`declarationConcern`, `expressionConcern` and `functionConcern` each return `Maybe Concern` for one
node. `Concern` carries the code, the rule name, the source span, a message and a help line.
[[Pudu Lint]] turns a concern into a finding with no fix.

`nameWords` splits a binding name into lower-case words. Underscore-separated parts are split
further at case boundaries, so `API_KEY`, `apiKey` and `csrfToken` all produce word lists that
the rules can test.

## Rules

| Code | Rule | Flags | Does not flag |
| --- | --- | --- | --- |
| `W7102` | secret-literal | a binding whose final name word is in `secretWords`, or is `key` preceded by a word in `secretKeyQualifiers`, or is `apikey`; the initializer is a string literal of at least `secretMinimumLength` characters | a lookup key such as `PROFILE_KEY`; a bare `key`; an empty or short placeholder; a non-literal initializer |
| `W7103` | blanket-unsafe | `unsafe { ... }` with no capability list; `unsafe fn` with no capability list | `unsafe(raw) { ... }`; `unsafe(raw) fn` |

The help text for `W7102` points to a run-time read through `Std.Env` or a secret store. The help
text for `W7103` names the capability list to write.

## Governance and algorithm

Both rules read one node and its direct fields. They do not follow names, types or control flow,
so each check is constant work per node and runs inside the single walk of [[Pudu Lint]].

The word tables, the qualifier table and the length floor are in [[Pudu Lint Constants]]. This
module reads those values and holds no literal words of its own.

## Negative logic and edge cases

- No dataflow. A secret passed through a variable, a call or a record field is not followed.
- A binding with a non-literal initializer, such as a call or a concatenation, is not flagged.
- A string literal shorter than the floor is not flagged, whatever the name.
- `unsafe` written with a capability list is never flagged, even when the list is wide.
- Only `unsafe` blocks and `unsafe fn` declarations are checked. Declared foreign signatures are not.

## Grill Log

- **Q:** Track secrets through dataflow? **A:** No. _Rationale:_ dataflow needs a whole-program
  pass and produces paths that look real but cross unrelated bindings. A syntax check runs at
  every node for no extra cost and makes no claim about values it cannot see. _Accepted:_ a
  secret reached through an indirection is missed. The rule names only what is written in
  place.
- **Q:** Flag every string literal bound to a secret-looking name? **A:** No. _Rationale:_ a
  name ending in `key` often names a setting or a table entry, such as `PROFILE_KEY` holding
  `"profile-settings"`. The qualifier list accepts `key` only after a word that marks a
  credential (`api`, `private`, `access`, `secret`, `signing`, `encryption`, `client`). The length
  floor of eight characters excludes empty strings and short labels, which are placeholders.
  _Accepted:_ a credential with a short literal value, or a key named without a qualifier, is
  missed.
- **Q:** Ask `unsafe` blocks for a written reason? **A:** No. _Rationale:_ the grammar keeps no
  reason text and the parser discards comments, so a reason could not be checked. A capability
  list is part of the syntax and names exactly what the block may do. Naming the capabilities is
  the least-privilege statement the language already has. _Accepted:_ a list that is wider than
  needed still passes.
- **Q:** Offer a safe fix for either rule? **A:** No. _Rationale:_ replacing a literal with a
  run-time read changes program behavior and needs a secret store the project may not have.
  Narrowing an `unsafe` grant requires knowing which capabilities the body uses. Neither edit is
  provably equivalent from syntax, so both findings carry no fix.

## Referenced by

[[Pudu Lint]] · [[Pudu Lint Constants]] · [[Pudu Lint Config]] · [[Pudu CLI Lint]] · [[Pudu Module Map]]
