---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Vault.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, security, keychain]
aliases: [Std Desktop Vault]
---
# Std Desktop Vault

## Purpose and interface

OS-native encrypted secret storage for desktop applications (auth tokens, refresh tokens, API
keys, and encryption keys) backed by the platform credential store with zero plaintext secrets on
disk:

- **macOS**: Keychain via `security` (`add-generic-password`, `find-generic-password`, `delete-generic-password`).
- **Linux**: Freedesktop Secret Service via `secret-tool` (`store`, `lookup`, `clear`), passing the secret on stdin.
- **Windows**: DPAPI `CurrentUser` encryption via `powershell` (`ProtectedData::Protect`/`Unprotect`) stored under `%LOCALAPPDATA%\Pudu\Vault`, passing the secret on stdin.

Exports:
- `type VaultError = EmptyKey(Str) | Unavailable(Str) | NotFound(Str) | Failed(Str)`
- `isAvailable() -> Bool`
- `store(service: Str, account: Str, secret: Str) -> Result[(), VaultError]`
- `read(service: Str, account: Str) -> Result[Str, VaultError]`
- `delete(service: Str, account: Str) -> Result[(), VaultError]`
- `explain(problem: &VaultError) -> Str`

## Invariants and negative logic

- `service` and `account` must be non-empty and free of NUL/newline control characters; invalid names fail with `EmptyKey`.
- Main-process-only: secrets are never exposed directly to the WebView bridge; applications expose narrow, capability-gated typed IPC commands if the frontend needs a derived token.
- Missing entries return `NotFound` rather than an empty string.

## Resolved Grill Log

- **Q:** Why keep Vault main-process-only instead of adding `window.__pudu.vault`? **A:** Keeping raw keychain read/write strictly in Pudu backend code prevents XSS or third-party scripts from exfiltrating stored credentials; apps that need auth state expose specific typed IPC commands.

## Dependencies and consumers

Uses [[Std Process]], [[Std Env]], [[Std Hex]], [[Std Path]], and [[Std Io]].
