---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Naming.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: LOW
coupling: 1.0
interface_stability: 0.9
tags: [module, small]
aliases: [Type Naming]
---

# Type Naming

## Purpose

Name the unsolved variables of the types a reader sees together. Checking leaves each variable with an internal number, which a reader cannot use. Mismatch reports, prompt types and the type a prompt shows for an entry pass their types through one renaming, so each variable reads as a letter and the same variable keeps the same letter within one display.

## Interface

### Signatures

```haskell
tidyVariables :: [Type] -> [Type]
leavesOf :: Type -> [Type]
```

### Behaviour

- Variables are named from `a` in the order they are read across the whole list, so a variable that occurs in two of the types has one name in both.
- A name that a declared parameter already has (a rigid type variable with that text) is passed over. A reader never sees a declared `a` change meaning.
- Declared parameters are not renamed. Only inference variables change name.
- A list with no unsolved variable is returned unchanged.

## Grill Log

- **Q:** Why rename at display rather than when variables are created? **A:** The number a variable carries is needed to tell variables apart while checking, and a letter chosen at creation would depend on what was checked first. Renaming at the edge of display makes each display read in its own order. _Rationale:_ the checker's identities stay stable, and only what the reader sees is ordered. _Rejected:_ naming variables when they are created.
- **Q:** Why skip names a declared parameter already has? **A:** A declared `a` in the same display would read as the variable it stands for. _Rationale:_ a reader must not confuse a variable the program wrote with one the checker made. _Rejected:_ renaming declared parameters, which would change the text of the program.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Unify]] · [[Repl Answer]]
