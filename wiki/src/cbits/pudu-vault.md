---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_vault.c"
fidelity: Active
grammar: "grammar/c11"
aliases: [Pudu Native Vault]
---
# Pudu Native Vault

## Purpose and interface

In-process operating-system credential store shared across macOS, Linux, and Windows:
- **macOS:** Security framework (`SecItemAdd`, `SecItemCopyMatching`, `SecItemUpdate`, `SecItemDelete`).
- **Windows:** Credential Manager (`CredWriteW`, `CredReadW`, `CredDeleteW`, `CredFree` from `advapi32`).
- **Linux:** `libsecret-1.so.0` loaded dynamically at runtime via `dlopen` (`secret_password_store_sync`, `secret_password_lookup_sync`, `secret_password_clear_sync`, `secret_password_free`), returning unavailable when the library is absent so [[Std Desktop Vault]] falls back cleanly.

Exports (declared in `pudu_vault.h`):
- `int32_t pudu_vault_available(void);`
- `int32_t pudu_vault_store(const char *service, const char *account, const uint8_t *secret, size_t secret_len);`
- `int64_t pudu_vault_read(const char *service, const char *account, uint8_t *out, size_t capacity);`
- `int32_t pudu_vault_delete(const char *service, const char *account);`

## Invariants and negative logic

- Secrets are transferred in process memory only; no subprocesses or argument lists are used.
- `pudu_vault_read` supports two-call sizing (`out == NULL` returns the required byte length) and returns negative status codes (`-1` not found, `-2` unavailable, `-3` failed).
- Arbitrary UTF-8 secrets (including newlines and quotes) round-trip verbatim.
- On macOS, `SecItemUpdate` is used when `SecItemAdd` reports `errSecDuplicateItem` so updates are atomic without delete-then-add windows.

## Grill Log

- **Q:** Why `dlopen("libsecret-1.so.0")` on Linux instead of linking `libsecret` at build time? **A:** Avoids adding a mandatory `libsecret-1-dev` build dependency to every Linux compiler build (including static musl builds) while still using native Secret Service in-process whenever `libsecret` is installed at runtime. _Rejected:_ build-time `pkgconfig-depends: libsecret-1`.
- **Q:** Why keep the CLI fallbacks in [[Std Desktop Vault]]? **A:** Minimal Linux environments without `libsecret-1.so.0` or headless test containers may still provide `secret-tool` or report unavailable cleanly. _Rejected:_ removing fallbacks.

## Dependencies and consumers

[[Eval Vault]] · [[Std Desktop Vault]] · [[src/_MOC]]

## Referenced by

[[src/cbits/_MOC]]
