---
type: module
path: "@root/src/Pudu/Eval/Compile/Walker.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile Walker]
---

# Eval Compile Walker

## Purpose and interface

The state a body compiles against, and the answers the compiler asks about where a name or a binding lives. [[Eval Compile]] builds closures from the syntax of a body; this module supplies what those closures need from the tree walker and from the layout of the body being compiled.

- `Code` is `Evaluator Value`: one compiled expression or statement, run in the environment of the call that reaches it.
- `Walker` is the record the compiler is given. Its fields are the tree walker's expression and statement evaluators, which handle every construct the compiler leaves to them; the loop needs and call needs of [[Eval Loop]] and [[Eval Call]]; `walkSlots`, the positions of the body being compiled when it runs on slots; and `walkLocals`, the names a local of that body may have.
- `slotOf` answers the slot a name has in the body being compiled.
- `settledName` answers whether a name can only mean what module scope binds it to.
- `turning` builds the loop needs for a loop whose compiled turn is given.
- `withBindings` runs code with a pattern's bindings, in slots or in a frame.
- `keepBindings` keeps the bindings of a `let` for the rest of its block.
- `unmatchedBinding` reports a destructuring binding whose value does not fit its pattern, as `E7013`.
- `evaluateOwnedCodes` runs compiled operands of an aggregate in source order, registering each consumed value.

## Algorithm and invariants

- `walkSlots` is `Just` exactly when the body runs on slots. A block of such a body opens no frame of its own, because every local has a position in the body's slot frame.
- `walkLocals` is set only for a function its module declared, where the captured frame count equals the module depth. The set is the names the body binds itself, its parameters, and the names type witnesses take in a call (`Self`, the type parameters, the implementation head's parameters, and the closure's witnesses). For any other closure it is `Nothing`, so `settledName` answers `False` and every name keeps the ordinary lookup.
- `withBindings` writes the bindings to slots only when the layout places every bound name. Otherwise it uses a frame of its own, so a name without a position stays reachable by name.
- `turning` supplies the loop's turn as its body and binds the turn's pattern bindings with `withBindings`. A loop on slots therefore writes each turn's binder into a slot, and a loop off slots binds it in a frame per turn, as the tree walker does.
- `keepBindings` writes a name with a position to its slot and binds any other name in the current scope.
- `unmatchedBinding` is the single definition of `E7013`. The tree walker and the compiled code both report a destructuring `let` through it, so the message and the span never differ.
- `evaluateOwnedCodes` registers each value at the span of the operand that produced it, before the next operand runs. A failure in a later operand therefore drops the earlier ones once, in reverse order.

## Dependencies and consumers

Requires [[Eval Loop]] for `LoopNeeds`, [[Eval Call Needs]] for `CallNeeds`, and the scope operations of [[Eval Env]]. Consumed by [[Eval Compile]], which compiles every construct against a `Walker`, and by [[Eval]], which builds the walker for the tree walker with `walkSlots` and `walkLocals` set to `Nothing`.

## Negative logic

- No slot for a name the layout does not place. A binding without a position goes to a frame.
- No settled name for a closure that is not declared by its module.
- No second definition of `E7013`, and no second order for operands.
- No walker field that holds a value of one call. Every field is fixed for the body being compiled.

## Grill Log

- **Resolved 2026-12-25, refs #1369**
- **Q:** Why does the walker carry the tree walker's evaluators as fields rather than importing them? **A:** The tree walker starts calls, and calls use compiled bodies. A record passed in keeps the two modules acyclic and leaves each loop and call written once.
- **Q:** Why does `walkLocals` stay `Nothing` for a closure its module did not declare? **A:** Its captured environment can hold a local of the same spelling as a module function. Only a declared function is known to see module names alone.
- **Q:** Why fall back to a frame in `withBindings` instead of failing? **A:** A binding without a position is valid: the tree walker binds it by name, so the frame keeps its meaning. _Rejected:_ a layout that places every pattern name, which would make a body's admission depend on its patterns.
- **Q:** Why one `unmatchedBinding` for both evaluators? **A:** Two copies of the message and its hint would drift, and the diagnostic is part of the program's observable output.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Compile]] · [[Eval Compile Operation]] · [[Eval Compile Site]] · [[Eval Compile Layout]] · [[CHANGELOG]]
