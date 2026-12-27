---
type: module
path: "@root/test/Pudu/Repl/Session/ContextSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, context]
aliases: [Repl Session Context Spec]
---

# Repl Session Context Spec

## Purpose and interface

Tests for the session's environment: what persists across entries, what a rejected entry leaves behind,
how the session is inspected and described, how kinds are reported, and how imports and redefinitions behave.
The spec checks that:

- bindings and declarations persist across entries, and an expression adds nothing to the context
- a mutable binding can be reassigned in later entries, and each assignment is a statement with no value
- a rejected entry (an undefined name, a type mismatch, or an assignment to an undeclared name) leaves the
  session unchanged
- inspection reports the exported names and does not change the session
- describing a name reports the record, the trait member, and the implementation for it, and an unknown name describes as nothing
- kinds report arity: a declared two-parameter type, a wired-in one-parameter type, a scalar, and an unknown name
- higher-kinded parameters keep their holes, and a constructor parameter with one or two holes is one input
  in the kind, so a binary constructor parameter is not counted as two
- an imported module is reachable at the prompt, a module that does not exist is refused with E2014, and a
  template declared at the prompt can be used by a later alias and value
- redefining a function replaces it in place, so only one copy appears in the context; a binding made again keeps both, and the later one answers the names that follow it

Exports `contextProperties` and the named context tests.

## Grill Log

- **Q:** Why does a rejected entry leave the session exactly as it was? **A:** The prompt is a sequence of
  states, and a failed entry should not alter the state the next entry reads. The session keeps the
  pre-submission value whenever an entry is refused.
- **Q:** Why is a redefined function replaced in place? **A:** Reloading a function at the prompt should change
  what later calls see, not add a second definition that makes the name ambiguous. The test counts the
  declarations after a redefinition to confirm there is one.
- **Q:** Why does a binding made again keep the earlier one? **A:** A function defined earlier that reads the name
  still holds the value it was defined over, so the earlier binding stays, and the later binding answers the
  names that follow. The test reads the later value at the name.

## Referenced by

[[00-INDEX]]
