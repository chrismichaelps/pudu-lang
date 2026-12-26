---
type: module
path: "@root/src/Pudu/Eval/Compile.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile]
---
# Eval Compile
## Purpose
Turn a function body into closures once, so running it does only the work: every decision the tree
walker makes about syntax on every step is made here, the first time the body is called.
## Interface
`compileBody :: Walker -> Closure -> FunctionBody -> Evaluator Prepared`, where a `Prepared` value holds
the body's layout and its code, `Code` is `Evaluator Value`, and `Walker` ([[Eval Compile Walker]])
carries the tree walker's expression and statement evaluators, its loop needs, its call needs, the
slots of the body being compiled, and the names a local of that body may have. `blockIntroducesBindings` decides whether a block takes a frame of its own, for both
evaluators.
## Governance and algorithm
Compiled: literals (an integer literal's kind read once), names (a module-scope function resolved
once, with a later local of the same first name still winning), unary and binary operators,
assignment to a place that needs no evaluation, `&&` and `||`, blocks, `let`, `return`, `if`,
`while`, `while let`, `loop` and `for` (through the tree walker's own loops, given compiled pieces; a
loop's turn binds its pattern's names through `loopTurn`, into slots when the body runs on slots),
`let ... else` and destructuring `let` (compiled pattern matches, with `E7013` from
[[Eval Compile Walker]] for a mismatch), `if let`, index
reads, field reads, tuples, arrays, record literals, `match` with guards, and calls (the call machinery's needs answer
each callee, receiver, and argument from its compiled code, keyed by span and, where two share a
span, by the syntax itself). Each call part is compiled once: a member callee is dispatched from
its receiver and is not itself read, and a direct call hands its compiled arguments to the general
form instead of compiling them again. What a call site settles is decided once per site
([[Eval Compile Site]]), and a binary operator's function is chosen once per site
([[Eval Compile Operation]]). Anything else runs through the tree walker for that one
expression, so the language is always runnable while coverage grows. Compiled code depends only on
the syntax and the program's literal kinds, never on one call's values, so one compilation serves
every call and every thread.
## Grill Log
- **Q:** Reimplement loops and calls in the compiler? **A:** No. _Rationale:_ the tree walker's
  loop and call code take their evaluators as parameters, so handing them compiled pieces keeps the
  step limit, control transfers, lending, and async in one place. _Rejected:_ a second loop and
  call implementation that could drift.
- **Q:** Resolve every name at compile time? **A:** Only functions in module scope. _Rationale:_
  they do not change after linking, while a module value could, and a parameter or local is
  different on every call. _Rejected:_ caching any binding found at compile time, which would freeze
  a function argument seen on the first call.
- **Q:** Read a compiled body's locals by name? **A:** Not when it runs on slots. _Rationale:_ a name
  that [[Eval Compile Layout]] placed is read and written by position, and a path or field read
  starting at one skips the module search, since a local is never a module. Its blocks open no
  frame. Everything else still reads the slot frame by name.
- **Q:** Send a call to a known module function through the general call machinery? **A:** Not
  when nothing is lent. _Rationale:_ for such a call the machinery's qualified-callee search,
  lending bookkeeping, and per-argument lookup all reach the same function with the same values; the
  compiled call evaluates the arguments and calls it directly (#428). A local of the callee's name,
  an `&mut` argument, or a callee with `&mut` parameters keeps the general path. The general path's
  per-argument code is found by where the argument starts rather than by comparing whole spans.
- **Q:** Decode a binary operator's text on every step? **A:** No. _Rationale:_ the operation is
  chosen when the body is compiled ([[Eval Compile Operation]]); `+ - * % < <= > >= == !=` on two integers compute directly,
  meeting the kinds and checking the result exactly as [[Eval Operator]]'s `checkedResult` does
  (#429). Any other operand pair, and remainder by zero, goes to the general `combine`, so values
  and diagnostics are unchanged. _Rejected:_ duplicating the full operator table, which would drift
  from the tree walker.
## Tuple parts and array items (#1408, #1409)

Member reads compile through `readMemberValue`, the same read the evaluator makes. A member carrying a trait is that trait's method in both, and a plain built-in name is the built-in in both (#1409).

## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Compiled Evaluation]] · [[Eval Compile Cache]] · [[Eval Call]] · [[Eval Compile Walker]] · [[Eval Compile Operation]] · [[Eval Compile Site]]

## Transparent MultiMap primitive calls

Known closures satisfying [[Eval MultiMap]]'s transparent-wrapper proof invoke
the two MultiMap primitives directly, retaining argument evaluation order, caller
shadowing, the inner primitive span, closure tally, and call depth. No library or
function spelling selects this path, and all other closures retain the existing call.

Resolved Grill Log: only captured builtin identity and an exact one-call body can
eliminate the wrapper frame; preserve defaults, async, lending, and shadowing
through the normal path whenever the proof does not hold.

Module-qualified calls parsed as `MemberExpression` must also reach the transparent
MultiMap wrapper selection. Previously the direct-call branch accepted only
`NameExpression`, so `MultiMap.add` and `MultiMap.contains` silently kept full
call setup despite being known module functions. Flatten member chains only for
lookup, and admit their direct path only when the MultiMap wrapper proof succeeds.
Other member calls retain their established dispatch.

## Unit-valued conditionals (#490)

For an `if` without `else`, compile the taken block normally and discard its
value only after successful execution; both normal paths yield `UnitValue`.
Condition evaluation, block scopes, effects, failures and control transfers
retain their existing order and behavior. Branch values remain intact when
an `else` exists.

Resolved Grill Log: select the unit-discarding action while compiling the
conditional and sequence it through the existing evaluator. Do not re-check
syntax at execution time or catch an unwind to produce unit.
## Declared field order (#519)

Compiled record literals look up the declared order when they run, not when
they compile, so a body compiled before every declaration is installed still
builds records in declaration order.
## Canonical record owners (#761)

Compile the complete projected record owner once with the field codes; preserve written field evaluation order and parity with the tree walker.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

## Named sum publication (#761)

Prepare [[Eval Record Construction]] constructor/order selection once beside field codes; execute field effects before storage reordering.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Records after the dev merge (#798)

Compiled record construction is `recordConstructor` followed by
`declaredOrder`, as the tree walker does.

## Each call part compiled once (#838)

A member callee is never read as an expression: the call machinery dispatches
it from its receiver. Compiling both the callee and that receiver compiled the
receiver's whole chain twice at every link, so compiling a chain of `n` method
calls cost twice as much at every link. `compileCall` now asks `calleeParts` what the call actually
reads and compiles the receiver, arguments, or callee exactly once. A direct
call compiles its arguments before asking for the general form and hands those
codes back through `compileCallKnown`, so the general form does not compile
them again. The tree walker remains the reference for every value and
diagnostic.

Resolved Grill Log: keep the call machinery's span-keyed table and compile each
part once per body. Rejected: a whole-body compilation memo keyed by source
span, which would reuse code for distinct generated syntax that shares a span.
## Construction operand cleanup (#1028)

Tuple, record and collection code registers each marked child in a temporary owner scope while evaluating left to right. A completed value takes ownership of its children; an aborted initializer leaves them for reverse-order cleanup. Direct named calls retain the same owner scope as calls routed through the general coordinator.

Resolved Grill Log: register a value only after its child code succeeds, and transfer only after the complete value has been constructed.

## Names a loop reads (#1363)

When a function is compiled, the names each loop in its body reads are worked out once and stored with the loop's code. A loop entered many times then reads that list and does not scan its body at each entry. The list is the same as the one the scan gives, so no value or diagnostic changes.

Resolved Grill Log: work the names out at compile time, because the body does not change between entries. Keep the scan's order, so the list gives the same packing order as before.

## Prepared bodies and per-site decisions (#1369)

A compiled body is stored as a `Prepared` value: its layout ([[Eval Compile Layout]]) and its code, found by the position where the body starts ([[Eval Compile Cache]]). A body whose only locals are its parameters also receives a layout.

Each call and method call decides once per site what its syntax settles. A module function or constant written by name is read once when no local of the body can hide it. Admitted closures are entered through [[Eval Call Enter]].

Resolved Grill Log, 2026-12-25, refs #1369:

- **Q:** Why does a parameter-only body now get a layout? **A:** Entry through [[Eval Call Enter]] writes the arguments to the body's positions, which needs a layout. _Rejected:_ keeping the rule that a body needs a local of its own before it takes slots, which left a small recursive function on the name path.
- **Q:** Why read a module name once? **A:** Module scope does not change after linking, and a body with no local of that spelling cannot see a different value. _Rejected:_ reading it on each call.

## Loops and destructuring bindings (#1369)

`while let`, `loop`, `let ... else` and destructuring `let` are compiled. A loop's iteration and step limit stay the tree walker's: the compiled turn is handed to it as `loopBlock`, and each turn's pattern bindings reach the body through `loopTurn` ([[Eval Loop]]). In a body on slots those bindings are written to their slots, so no frame is opened per turn. A destructuring `let` whose value does not fit its pattern reports `E7013` through the function both evaluators share ([[Eval Compile Walker]]).

Resolved Grill Log, 2026-12-25, refs #1369:

- **Q:** Why write each turn's bindings to slots rather than open a frame per turn? **A:** The layout gives each binder one position and each turn writes it before the body reads it, so a turn cannot see the previous turn's value. _Rejected:_ a frame per turn, which is the cost this change removes.

## Split helpers (#1369)

The walker's state and its binding helpers are in [[Eval Compile Walker]]. The choice of a binary operator's function is in [[Eval Compile Operation]], and the decisions a call site settles, including the direct entry it keeps, are in [[Eval Compile Site]]. This module keeps the code that turns each syntax form into closures.

Resolved Grill Log, 2026-12-25, refs #1369:

- **Q:** Why split these helpers out of the compiler? **A:** The compiler module had grown past the size a reader can hold at once, and each helper answers one question about the body being compiled. _Rejected:_ a single module of helpers beside the compiler, which would hide the questions they answer.
