---
type: module
path: "@root/lib/Std/Types/Function.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.76
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types Function]
---

# Std Types Function

## Purpose

Compile-time function signature introspection and composition templates (`Parameters`, `Return`, `UnwrapAsync`, `ReturnOk`, `ReturnErr`, positional argument extractors, and pipeline output types).

## Interface

Exports `Parameters`, `Return`, `UnwrapAsync`, `ReturnOk`, `ReturnErr`, `ReturnSome`, `AsyncReturnOk`, `AsyncReturnErr`, `FirstArg`, `SecondArg`, `ThirdArg`, `Pipe2Return`, `Pipe3Return`, `ToSync`, `ToAsync`, `ToPure`.

## Governance

- Rejects non-function inputs via `ReturnType`/`Params` (`E1073`).
- Preserves `async fn(...) -> R` as `Task[R]` in `Return` and unwraps `Task[R]` to `R` in `UnwrapAsync`.
- `ReturnSome[F]` is `ReturnType[F] extends Option[infer O] ? O : Never`.
- `AsyncReturnOk[F]` is `ReturnType[F] extends Task[Result[infer O, _]] ? O : Never`; `AsyncReturnErr[F]` is `ReturnType[F] extends Task[Result[_, infer E]] ? E : Never`. Anything other than `Task[Result[...]]` gives `Never`.

## Grill Log

- **Q:** Should `FirstArg` work on 1-arg and multi-arg functions alike? **A:** Yes; `Params[F]` is a tuple for multi-arg functions and a single type for 1-arg functions, so `Params[F] extends (infer A, _) ? A : Params[F]` handles both cleanly.
- **Q:** Why separate async variants instead of unwrapping `Task` inside `ReturnOk`? **A:** `ReturnOk` keeps its meaning for synchronous functions; the async variants match `Task[Result[...]]` directly and give `Never` for anything else. Refs #1161.

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
