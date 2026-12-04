---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vault.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Eval Vault]
---
# Eval Vault

## Purpose and interface

Haskell FFI bridge from the evaluator to [[Pudu Native Vault]] (`cbits/pudu_vault.c`), exposing
`vaultAvailable`, `vaultStore`, `vaultRead`, and `vaultDelete` as `IO (IoOutcome ...)` actions with
leading status tags (`not-found:`, `unavailable:`, `failed:`) matching the convention of [[Eval Webview]].

## Invariants and negative logic

- All four builtins are registered in `effectBuiltins` in [[Eval Effect]] so confined mode refuses credential store access.
- `vaultRead` measures the secret byte length on the first call, allocates an exact buffer, copies, and decodes UTF-8.

## Resolved Grill Log

- **Q:** Why return prefixed error strings (`not-found:`, `unavailable:`, `failed:`) instead of custom evaluator ADTs? **A:** Matches [[Eval Webview]]'s zero-coupling contract so `Std.Desktop.Vault` owns `VaultError` without hardcoding its constructors in the Haskell runtime. _Rejected:_ runtime-constructed `VaultError`.

## Dependencies and consumers

Uses [[Pudu Native Vault]] and [[Eval Io]]. Consumed by [[Eval Effect]].
