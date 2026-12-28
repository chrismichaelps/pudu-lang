---
type: module
path: "@root/lib/Std/App/Secret.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, application, security, secrets, redaction]
aliases: [Std App Secret]
---

# Std App Secret

## Purpose and interface

A secret value that cannot be accidentally logged, serialized, or disclosed in error diagnostics. Enforces explicit redaction and provides constant-time equality comparisons to prevent side-channel timing attacks.

Exports:
- `type Secret = { raw: Str }`: An opaque container encapsulating a sensitive credential.
- `secret(value: Str) -> Secret`: Wraps a string as a protected secret.
- `reveal(s: &Secret) -> Str`: Explicitly unveils the sensitive string when passing to authenticated drivers or cryptographic functions.
- `redact(s: &Secret) -> Str`: Answers `"[REDACTED]"` for safe inclusion in logs, traces, and audit messages.
- `redactKey(s: &Secret, visibleSuffix: Int) -> Str`: Answers a partially masked string (e.g., `"••••••4f2a"`) for safe credential identification in audit logs.
- `constantTimeEquals(a: &Secret, b: &Secret) -> Bool`: Compares two secrets in constant time, preventing timing attacks on token verification.

## Reading and measuring

A `Secret` decodes from a JSON text, so a typed configuration holds one from the start. A decoding
failure reports what was written as a type mismatch and never the text itself. A rule on a secret
such as `@atLeast` or `@atMost` measures its length in characters, through [[Std Json Rules]].

`constantTimeEquals` delegates to the crypto module's secret comparison, which the source documents as
a comparison that does not stop at the first mismatch.

## Grill Log

- **Q:** Why make `Secret` an explicit type instead of relying on conventions? **A:** String-based secrets invariably leak into log aggregators, exception messages, and traces. Making `Secret` a distinct nominal type requires explicit `reveal` calls to reach the payload, and guarantees that formatting functions default to `[REDACTED]`.
- **Q:** Should a secret read from configuration be a plain text? **A:** No; it decodes as `Secret`, so the type is held from the first read. _Rationale:_ a configuration value that starts as text can be logged before the program has decided it is secret.
- **Q:** Does `redactKey` expose key length? **A:** No; `redactKey` produces a fixed mask prefix (`"••••••••"`) followed by at most `visibleSuffix` characters, preventing key length inference.

## Dependencies and consumers

- Consumed by application configuration ([`Std App Config`]), [[Std App Settings]] for typed configuration, database credentials, HTTP server authentication, and security auditing.

## Referenced by

[[src/Std/_MOC]] · [[2026-09-06-application-stack]] · [[WEB]] · [[Std Json Rules]]
