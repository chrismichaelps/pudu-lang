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

Exports `Parameters`, `Return`, `UnwrapAsync`, `ReturnOk`, `ReturnErr`, `FirstArg`, `SecondArg`, `ThirdArg`, `Pipe2Return`, `Pipe3Return`, `ToSync`, `ToAsync`, `ToPure`.

## Governance

- Rejects non-function inputs via `ReturnType`/`Params` (`E1073`).
- Preserves `async fn(...) -> R` as `Task[R]` in `Return` and unwraps `Task[R]` to `R` in `UnwrapAsync`.

## Grill Log

- **Q:** Should `FirstArg` work on 1-arg and multi-arg functions alike? **A:** Yes; `Params[F]` is a tuple for multi-arg functions and a single type for 1-arg functions, so `Params[F] extends (infer A, _) ? A : Params[F]` handles both cleanly.

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
