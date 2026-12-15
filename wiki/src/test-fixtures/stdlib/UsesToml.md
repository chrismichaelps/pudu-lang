---
type: module
path: "@root/test-fixtures/stdlib/UsesToml.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Toml]
---

# Uses Toml

## Purpose and interface

What a configuration file promises, checked against the shapes the format actually holds rather than against the ones easiest to read.

Imports:

- `import Std.Option as Option`
- `import Std.Result as Result`
- `import Std.Toml {Boolean, Text, Whole}`
- `import Std.Toml.Read as Read`
- `import Std.Toml as Toml`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A key and a value, with comments and blank lines around them.

## Referenced by

[[Std Option]] · [[Std Result]] · [[Std Toml]] · [[Std Toml Read]]
