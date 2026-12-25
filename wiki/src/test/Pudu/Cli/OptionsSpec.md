---
type: module
path: "@root/test/Pudu/Cli/OptionsSpec.hs"
fidelity: Active
aliases: [Cli Options Spec]
---

# Cli Options Spec

## Purpose and interface

Checks [[Cli Options]]. Options written before a path and after it read alike. An option switched
off with `-/-name` has no effect on the run. An option switched off with an unknown name, a missing
value or a refused value is refused. `--` ends the options, and a lone `-` is read as a path.

## Grill Log

- **Q:** Should an option switched off be accepted without a check on its value? **A:** No; a value
  it takes must be present and valid, so a mistake shows when the option is written.

## Dependencies and consumers

[[Cli Options]] · [[Repository Test Runner]]

## Referenced by

[[src/test/_MOC]] · [[Cli Options]]
