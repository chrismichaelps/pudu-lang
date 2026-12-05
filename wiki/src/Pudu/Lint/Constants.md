---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lint/Constants.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, tooling, lint, constants]
aliases: [Pudu Lint Constants]
---

# Pudu Lint Constants

## Purpose and interface

Hold the codes and rule vocabulary that `pudu lint` reports under, and the word tables the
security rules read. Each code is a `Text` constant; each table is a `Set` or an `Int`.

| Name | Value | Meaning |
| --- | --- | --- |
| `redundantBooleanComparison` | `W7101` | a comparison with a Boolean literal that the operand already is |
| `secretLiteral` | `W7102` | a secret-shaped binding initialized with a string literal |
| `blanketUnsafe` | `W7103` | an `unsafe` block or function that names no capability |
| `secretWords` | secret, password, passwd, passphrase, token, credential, credentials | final name words that mark a secret |
| `secretKeyQualifiers` | api, private, access, secret, signing, encryption, client | words that make a final `key` a secret key |
| `secretMinimumLength` | 8 | shortest string literal a secret rule flags |

The codes are registered in [[Pudu Lint Config]] as `knownWarningCodes`. A code used in a rule
must also appear there, or a suppression of it is rejected.

## Governance

Rules and the documentation for them read the same values. A change to a code or a word table is
made here and nowhere else.

## Grill Log

- **Q:** Keep each code next to the rule that emits it? **A:** No. _Rationale:_ suppression policy,
  the CLI output and the rule modules all need the same code text. A single module means a typo
  in one place cannot give a rule a code that policy does not admit. _Accepted:_ the rule modules
  import names from here rather than defining their own.
- **Q:** Make the word tables configurable per project? **A:** No. _Rationale:_ the rule's meaning
  must not change between machines or projects, and a configurable word list would move the
  claim to the configuration file. _Accepted:_ a project that needs a new word waits for a
  compiler change.
- **Q:** Use a length floor of eight? **A:** Yes. _Rationale:_ values shorter than that are
  overwhelmingly labels, placeholders and empty defaults. The floor excludes them and keeps the
  rule to values that look like credentials.

## Referenced by

[[Pudu Lint]] · [[Pudu Lint Security]] · [[Pudu Lint Config]] · [[Pudu CLI Lint]]
