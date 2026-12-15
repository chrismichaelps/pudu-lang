---
type: module
path: "@root/src/Pudu/Compiler/Lower/Drop.hs"
fidelity: Active
domain: "[[Core IR]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, compiler, ownership]
aliases: [Compiler Lower Drop]
---

# Compiler Lower Drop

## Purpose

Lower ownership ends into native Core: adopt the locals that own a value
needing drop, emit a drop call where a scope ends, and build one glue function
per needs-drop type that runs the type's own `drop` and then its parts.

## Interface

`ownedAt`, `adoptLocal`, `adoptOwned`, `adoptLocals`, `ownedLocals`,
`ownedResultLocal`, `captureOwnedOperands`, `constructWithOwnedOperands`,
`callWithOwnedOperands`, `dropValue`, `droppingBlock`, `closingScope`,
`droppingAll`, `droppingLoop`, `needsDropType`.

## Algorithm

`ownedAt` asks the current module's `scopeOwned` set whether checking marked
the binder or statement at a span. Spans restart in every module, so only the
module whose function is being lowered can answer.

`adoptLocal` registers a binder whose type needs drop: the local id joins
`lowerOwned`, and the function's `contextOwnedLocals` entry records the local
with its glue, in bind order. `adoptOwned` makes a local own its value whatever its binder: `adoptLocal`
checks `ownedAt` and then delegates to it. `ownedLocals` answers the ids of the
bound locals whose binders checking marked owning, so a caller can hand that set
to a lifted body. `adoptLocals` folds over a pattern's or a
parameter list's binders. A named function's parameters and a closure's are
both adopted this way; [[Compiler Lower Function Body]] and [[Compiler Lower Lambda]] each close the scope that holds them.

`captureOwnedOperands` evaluates operand lists into held locals when at least
one operand is an owned temporary. Because [[Compiler Lower Function Body]]
already bound and adopted each owned temporary's local before later operands
were lowered, `captureOwnedOperands` unwraps the temporary's `CoreBlockValue`
and keeps that existing local live (rather than moving it out into a fresh
local via `CoreTakeLocal`), so early exits (`?`, `return`, `break`, `continue`)
or stops in any later operand drop earlier owned operands in LIFO order before
unwinding; once construction or call staging completes, `CoreRelease` /
`CoreTakeLocal` disarms the owner local so the enclosing scope does not
double-drop it.

`dropValue` asks `glueFor` for the type and, when there is one, emits
`CoreEvaluate (CoreCall glue [value])`. `droppingBlock` drops the innermost
scope; `droppingAll` drops every open scope, parameters included;
`droppingLoop` drops the scopes opened inside a loop for a transfer to it.
`closingScope` keeps a finished block's result in a fresh local, drops the
scope, and answers a block whose result reads the kept local; a block whose
result is `CoreNeverType` left through a transfer that dropped already, so it
is left alone.

`needsDropType` is true when the type has its own `drop` method or any part
does. A visited set stops a self-holding type from recursing forever.

`glueFor` makes one function per needs-drop type, keyed by `::drop::` plus
the exact structural `CoreType` encoding. The key preserves canonical nominal
identity, generic arguments and layout; it is an internal function identity,
not a C identifier. Flattening and sanitizing a type name would alias distinct
identities such as `M.A_B` and `M_A.B`. The key is marked made before the body
is built, so a type that holds itself calls the glue being built. `glueBody`
runs the user's `drop` on the whole value through `dropTarget` (specializing
generic `Drop` implementations as needed and calling the loaned instance directly),
writes the returned value back into `self`, then drops tuple members, record fields or sum
payloads in declaration order. A `KernelPresent` guard keeps an emptied value
from being dropped again.

## Negative Logic

A type that needs no drop gets no glue and no drop call. A moved local is
empty, so its slot is skipped by the runtime drop table; the lowering still
emits the call where the scope ends, and the glue's presence guard makes the
call a no-op.

A block that stopped (a refusal) is not closed; no program is emitted.

## Edge Cases

A sum glue binds each variant's payload to locals and drops the locals in
declaration order. A tuple's members are dropped by index. A record's fields
are read through `CoreField` and dropped in declaration order. Nominal glue
keys preserve module/type segment boundaries even when punctuation and `_`
would collapse to the same C-safe spelling. The glue's own `self` is a
parameter, not an owned local, because the caller transfers the only reference
to it.

## Resolved Grill Log

- **Q:** Why one glue function per type instead of inlining the drops at each
  scope? **A:** A type's parts and its user `drop` are the same everywhere;
  one function keeps the drop order in one place and lets the runtime drop
  table name a function index. _Rationale:_ repeated inlining would multiply
  code and let two sites disagree.
- **Q:** Why mark the glue key before building its body? **A:** A recursive
  type's glue calls itself for its own part. _Rationale:_ the key is the
  recursion point, and the function table is filled after the body is built.
- **Q:** Why is the `KernelPresent` guard in the glue rather than at every
  call? **A:** A moved local's slot is empty at scope end, and the same glue
  is called from the runtime drop table after a stop. _Rationale:_ one guard
  covers both paths without a second lowering rule.
- **Q:** Why does the glue key retain the exact structural type encoding?
  **A:** Distinct nominal keys can collapse when module separators and
  underscores are sanitized (`M.A_B` versus `M_A.B`). _Rationale:_ glue
  identity must agree with type identity, regardless of the C spelling used
  for profiler labels.

## Grill Log

- **Q:** Why are call operands staged before their source owners are disarmed?
  **A:** A later operand or projection may stop. Staging first means earlier arguments remain owned by the caller's drop table until the call actually happens; a call with no owning operand keeps the allocation-free path.
- **Q:** In what order are scope locals dropped on a way out?
  **A:** Newest first within a scope and innermost scope first, which is reverse declaration order. Each local is taken as it drops, so a later exit sees it empty.
- **Q:** What makes a type need drop?
  **A:** Either it has its own `drop` instance or it holds a part that needs drop. The glue function runs the type's `drop` with the whole value first, then its parts in declaration order.

## Referenced by

[[Compiler Lower]] · [[Compiler Lower Body]] · [[Compiler Lower State]] · [[Core Frame IR]] · [[Backend Runtime]] · [[Native Emission Coverage]]
## Temporary operands (#1028)

An expression marked as an owner is captured in a fresh local and adopted by the current native scope. `ownedResultLocal` identifies the source owner, while `captureOwnedOperands` returns the adopted capture local that now holds it. Every staged projection is adopted too, so a stop while a later operand is evaluated leaves each live value in the function drop table.

Aggregate construction keeps captured owners through projection and result construction. It first adopts the completed result, then raw-releases the source captures' extra references; this avoids duplicate references without running user drop code while the result still owns the resource. Calls stage and adopt the complete argument list, release captured sources only after validation, then hand staged arguments to the callee. A failure before that boundary leaves source owners live.

Resolved Grill Log: keep the fast path when no operand needs drop. A captured value is moved or retained into one tracked local; successful construction raw-releases the prior reference exactly once, and calls transfer only after the target and argument layouts are valid. This internal release is separate from a Pudu drop and requires a retained destination first.

Calls stage every operand before invoking the call builder. When validation
completes, the call consumes staged owners by `CoreTakeLocal`; the generated
frame transfer descriptor keeps each `$taken` cell live until callee frame
admission. Thus a stop while later operands evaluate drops earlier captures,
and a depth/allocation refusal drops the staged argument in the caller.
Successful admission zeros the caller cell and gives the callee its reference
without a retain.
