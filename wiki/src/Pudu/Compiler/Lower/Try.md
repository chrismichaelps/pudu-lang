---
type: module
path: "@root/src/Pudu/Compiler/Lower/Try.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Try]
---
# Compiler Lower Try

## Purpose and interface

`lowerTry` lowers `value?` to a two-arm `CoreMatch` over the operand: the
success variant (`Ok` or `Some`) binds its payload, which is the expression's
value, and the failure arm returns from the enclosing function. This is the
evaluator's `unwrapTry`.

## Resolved Grill Log

- **Q:** Return the failure value itself? **A:** It is rebuilt: `Err(e)` from
  a `Result[Int, E]` returned out of a `Result[Str, E]` function is the same
  value, but a different native layout. Its payload is read from the bound
  local, so it runs no code twice.
- **Q:** What is the enclosing result in `main`? **A:** The entry's checked
  result, kept in `lowerDeclaredResult` for `?` alone. Feeding it into the
  entry's own result handling made a body ending in `print(...)` lower as a
  Result-returning `main`; that path keeps starting from nothing.
- A Never operand passes its transfer through; `?` of print's Result refuses.
  Mismatched failure types cannot reach here (checking rejects them) and refuse
  if they do.

## Dependencies and consumers

[[Compiler Lower State]] · [[Compiler Lower Control]] · [[Core IR]]

## Grill Log

- **Q:** What does `.await` share with `?`?
  **A:** The same lowering on an already lowered value. A task that answers a failure leaves the awaiting function with that failure, exactly as `?` does on an operand.

## Referenced by

[[Compiler Lower Body]]

## Mutable loans (#651)

The failure a `?` returns passes through `loanedValue`, so a loaned function
answers its parameters' finals beside it. See [[Compiler Lower Loan]].

## Await failures (#846)

`.await` shares `unwrapOrLeave` with `?`: a task answering `Err` leaves the
awaiting function with that failure, joining every scope open around it. The
failure is in hand before the joins run. Resolved Grill Log: one unwrap path
keeps `?` and await failure spans, loaned finals and scope joins identical.

## Runtime layouts in sum payloads (#956)

Resolved Grill Log: Read the physical success and failure payload types. Rebuild a failure in the enclosing result carrier before returning and joining scopes.
## Drops before a failure leaves (#1028)

`?` and an awaited failure drop every open scope before the scopes it leaves
are joined, so a value that needs drop is released on the way out. The
failure is in hand before the drops run.

Resolved Grill Log: the drops come before the joins, so the failure carrier
is built from a scope that no longer owns anything.
