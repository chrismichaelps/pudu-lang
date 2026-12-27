---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Function.hs"
fidelity: Active
layer: 5
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Function]
---

# Eval Vm Tagged Function

## Purpose and interface

Layer 5 planner for a whole function that calls itself. The body of a closed module function is planned once
as one tagged region. A call to the function's own name becomes a move of the arguments and of the shared
constants into the next register window, followed by a CALL, so the recursion runs inside the VM instead of
on the evaluator. The module exports one function.

```
planTaggedFunction :: Text -> Span -> [(Text, TaggedKind)] -> FunctionBody -> Evaluator (Maybe TaggedRegion)
```

The arguments are the function name, the body span, the parameter names with their kinds, and the body.
`Nothing` leaves the body to the evaluator. The region is run by [[Eval Vm Tagged Run]], and the loop tier
that plans and runs it is [[Eval Loop Tier]].

## Algorithm and invariants

- Parameters occupy the first registers of a frame, in declaration order.
- Every frame has one width, the stride: the number of registers the plan uses. A plan wider than
  `frameLimit` (1024 registers) is refused, and so is a plan of width zero.
- The shared constants are allocated after the parameters, in order. Each constant sits at the same register
  in every frame.
- A call to the function's own name is lowered by [[Eval Vm Tagged Call]] as placeholders: one move per
  argument, one move per shared constant, then the CALL. The placeholders are filled once the stride is
  known. A shadowing parameter of the same name is not a self call.
- The answer of the outermost frame is moved to the answer register, and RET hands it back to register 0.
  A HALT follows the RET, so the JIT scans of the region stop at the end of the code.
- The answer kind is not known before the body is planned. Planning starts from the guesses platform Int,
  Float, Bool, and Str, in that order. Each guess is planned up to three times (`planAttempts`). A guess that
  fails to plan moves on to the next guess.
- Where the kind of the tail and the kind of a `return` disagree, the next attempt assumes the kind that was
  not read from the guess. An attempt is kept only when its assumed kind, its agreed kinds, and its set of
  shared constants all match the plan that produced them.
- A body ending in `return` has no tail. Its answer kind is the kind of its return.
- An answer kind is returnable to the evaluator when `isNested` holds for it. A map and a pending part are not returned.
- Aggregate parameters are borrowed, so no frame writes them in place. Copied kinds are owned by their frame.
- The function's own name, with the body span, is recorded in `trInlined`. A kept plan is therefore checked
  again against the body the name holds before it is reused (see [[Eval Loop Plan Cache]]).
- A body with no self call is refused, because its calls would not run in the VM.

## Failures and negative logic

- A body with no self call is refused.
- A body whose plan fails under every guess is refused.
- A plan wider than `frameLimit` is refused.
- An argument whose kind differs from the frame's parameter kind is refused at the call site. See
  [[Eval Vm Tagged Call]].
- A plan that does not agree with itself after three attempts is refused.

## Dependencies and consumers

Requires [[Eval Vm Tagged Emit]] for the emitter record, [[Eval Vm Tagged Isa]] for CALL, MOV, RET, and HALT,
[[Eval Vm Tagged Kind]] for the kinds, and [[Eval Vm Tagged State]] for the planner state. Consumed by
[[Eval Vm Tagged]], which re-exports it, and called by the function tier in [[Eval Loop Tier]].

## Resolved Grill Log

Resolved 2026-12-15, refs #1212.

- **Q:** Why one window width for every frame? **A:** The CALL check then stays one comparison: the callee window
  ends at the caller's base plus twice the stride. Every frame also holds the parameters and the shared constants
  at the same registers, so a call writes the same offsets in every frame and needs no width per call site.
- **Q:** Why are the shared constants copied on every call rather than read from frame 0? **A:** The constants
  are poked into frame 0 once per run, and no other frame holds them. A callee frame reads only its own
  registers, so each call copies them, one move each, the same way it copies its arguments.
- **Q:** Why plan the body again rather than infer the parameter and answer kinds from the source? **A:** The
  kinds the plan records come from the same emitters that run the body, so they agree with the code that
  executes. Inference would repeat the kind rules and could disagree with them. The attempts are capped at three
  for each guess, so the repeated planning stays bounded.

Resolved 2026-12-25.

- **Q:** Why may a function answer an array or record when it could answer only a scalar or text? **A:** The evaluator reads the answer back from the slot after the run. A shared answer is marked held twice where the call site reads it, so a later write copies first. A map is not answered, because a lookup may index it in place.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Loop Tier]] · [[Eval Vm Tagged Call]] · [[src/Pudu/Eval/_MOC]]

## Declaring scope (#1353)

- The body of a self-calling function is planned in the scope where the function was declared.
- A call to the function's own name is a self call only when that name means the same body in the declaring scope.
- The kept plan records the body's nested names with their scope, so [[Eval Loop Plan Cache]] can check them on reuse.

## Constants of a self-calling body (#1356)

- A self-calling function reads its constant names in its declaring scope under the same rule as a called body. A name with a value of a supported scalar or text kind becomes a constant of the plan, and the value is recorded as a `Held` entry, so [[Eval Loop Plan Cache]] checks it on reuse.
- The rule applies only when the function has a declaring scope of its own. See [[Eval Vm Tagged Call]].

Resolved 2026-12-25, refs #1356.

## Variant parts

- The answer kinds tried first are the answer guesses of the body. The kinds of the parameters are tried after them, with repeats removed.
- The answer kind of a function is the join of its final value and its early returns, through `joinKind`.
