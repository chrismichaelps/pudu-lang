---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Program/Kept.hs"
fidelity: Active
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, cache]
aliases: [Compiler Program Kept]
---

# Compiler Program Kept

## Purpose and interface

`KeptProgram` holds what one compile learned about the modules its root imports: for each
module, its source and frontend, its expanded frontend, its elaborated module, its compile
result, and the lifecycle settings the compile used. Export `KeptProgram`, `keepProgram`,
`keptFrontend`, `keptGraph` and `keptResult`.

```haskell
keepProgram :: Module -> KeptProgram -> Maybe KeptProgram
keptResult :: Module -> Map ModuleName Module -> KeptProgram -> Map ModuleName CompileResult
```

- `keepProgram` takes the root module and the program of one compile. It answers nothing when
  any module had an error or when an imported module imports the root. Otherwise it answers the
  program with the root's derived implementations removed from every module held, and with the
  compile results of every module the root asked a derive of removed.
- `keptResult` gives back the compile results of the kept modules, except those the root had an
  implementation derived into this time. Each such module is elaborated again by the next compile.
- `keptFrontend` gives back the source and frontend of a module when the file read now has the
  same name and text as the kept one.
- `keptGraph` gives back the whole kept program when the modules discovered now are exactly the
  kept ones, each unchanged, for the same root name and lifecycle settings.

## Algorithm and invariants

Files are read again on every compile, so an edited, added or removed file is seen. No timestamp
and no earlier file read decides reuse; the name and the text read now are the whole test.
A kept module supplies its frontend, expanded frontend, elaborated module and compile result to
the next compile only through `keptFrontend` or `keptGraph`, so a module is never reused under a
name or text it was not compiled from.

## Negative logic and edge cases

- A program with any error is not kept. The next compile starts cold.
- A module that imports the root forms a cycle through the root, so no kept program is produced.
- An added or removed module changes the discovered set, so `keptGraph` answers nothing.
- A changed root name or changed lifecycle settings make `keptGraph` answer nothing.
- A module the root derives an implementation into is held without that implementation and
  has no kept compile result, so it is compiled again on the next compile.

## Derived implementations

When the root asks for a derive, the generated implementation is placed in the imported module
that declares the trait. The invariant is:

- A kept module is held without implementations generated for the root.
- An imported module that received one has no kept compile result, so it is compiled again.

## Grill Log

- **Q:** Why are implementations generated for the root removed from what is kept? **A:** They
  belong to the root text of one compile. Keeping them would report an overlap when the same
  derive is asked again, or leave an implementation behind after the root stops asking.
  _Rationale:_ the kept program must answer the same as a fresh compile of the same root, which
  holds only when each compile supplies its own derived implementations.

- **Q:** Decide reuse from timestamps, from the earlier discovery, or from the names and texts
  read now? **A:** Names and texts read now. _Rationale:_ every compile reads the files again, so
  an edit, addition or removal is observed without a second source of truth. _Rejected:_ file
  timestamps, a cache of earlier reads, and reuse of a graph whose files were not read.

## Linkage and referenced by

Requires [[Compiler Pipeline]], [[Syntax Tree]], [[Source]] and [[Lifecycle Settings]]. Consumed by
[[Compiler Program]] through `compileProgramSourceKeeping` and by [[Repl Session]].
[[src/Pudu/Compiler/_MOC]] · [[Compiler Program Kept Spec]]
