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

- **Native in-process store ([[Pudu Native Vault]] via [[Eval Vault]])**: preferred on every platform when `vaultAvailable()` is true — macOS Security framework (`SecItemAdd`/`SecItemCopyMatching`/`SecItemUpdate`/`SecItemDelete`), Windows Credential Manager (`CredWriteW`/`CredReadW`/`CredDeleteW` via `advapi32`), and Linux `libsecret-1.so.0` loaded dynamically at runtime (`dlopen`). Secrets stay in process memory and arbitrary UTF-8 including newlines round-trips verbatim.
- **CLI fallbacks** (used only when the in-process store is unavailable): macOS `security -i` (stdin), Linux `secret-tool` (stdin), and Windows PowerShell DPAPI under `%LOCALAPPDATA%\Pudu\Vault`.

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
- **Q:** Pass the secret with `-w` on the command line? **A:** No. Another process can read argument lists while the command runs. _Rejected:_ argv secrets.

## Dependencies and consumers

Uses [[Eval Vault]], [[Std Process]], [[Std Env]], [[Std Hex]], [[Std Path]], and [[Std Io]].

## Grill Log

- **Q:** Is the secure store used when the OS does not provide one?
  **A:** The availability check reports it, so a caller can choose a fallback rather than assume encryption is present.
- **Q:** What key identifies a stored secret?
  **A:** The pair `(service, account)`, so one secret per application and identity.

## Referenced by

[[src/Std/_MOC]]
