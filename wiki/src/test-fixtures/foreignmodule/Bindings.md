---
type: module
path: "@root/test-fixtures/foreignmodule/Bindings.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, ffi]
aliases: [Foreign Module Bindings]
grammar: "[[grammar/pudu]]"
---

# Foreign Module Bindings

## Purpose and interface

Fixture declaring a `foreign "c"` block in its own module. It exports an opaque `Box` type and three
functions: a constructor whose result is `owned` and released by `pudu_ffi_cpp_box_delete`, a reader,
and the delete function. Consumers reach these bindings through an import, as in
[[Foreign Module Main]].

## Grill Log

- **Q:** Why is the constructor's result marked `owned ... by` a delete function? **A:** The owned
  annotation names the release function for the handle, so the handle's lifetime is tied to the
  binding that created it rather than left to the caller.

## Referenced by

[[Foreign Module Main]] · [[Testing]]
