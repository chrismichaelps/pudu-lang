---
type: module
path: "@root/lib/Std/Auth/Jwt.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, jwt, security]
aliases: [Std Auth Jwt]
---
# Std Auth Jwt

## Purpose

Hardened RFC 7519 HS256 JWT signing and verification, immune to `alg: none` bypass, algorithm confusion, and signature timing attacks.

`defaultVerifyOptions(nowSeconds: Int) -> VerifyOptions` builds the strict default verification policy: `exp` is required and the leeway is zero.

## Interface

- `Claims`, `VerifyOptions`, `JwtError`
- `signHs256(claims: &Claims, secret: &Bytes) -> Result[Str, JwtError]`
- `verifyHs256(token: Str, secret: &Bytes, options: &VerifyOptions) -> Result[Claims, JwtError]` — strictly whitelists `"alg":"HS256"`, rejects `crit` extensions, `b64: false`, non-canonical Base64URL, duplicate JSON keys, wrong-typed registered claims, and empty secrets; compares HMAC-SHA256 in constant time (`Crypto.bytesMatch`); enforces `exp`, `nbf`, `iss`, and `aud`.

## Resolved Grill Log

- **Q:** Allow dynamic algorithm dispatch from the JWT header? **A:** Never. Algorithm is fixed in the function signature (`verifyHs256`), and any other `alg` value (including `"none"` or `"RS256"`) is rejected before claims are trusted.

## Grill Log

- **Q:** Is any part of the token trusted before the header is validated?
  **A:** No. The header is decoded and strictly validated first, as RFC 8725 requires, and nothing else is read until it passes.
- **Q:** Are critical extensions and unencoded payloads accepted?
  **A:** No. Unknown critical extensions and `b64: false` payloads are rejected.
- **Q:** How is the signature compared?
  **A:** In constant time, through `Crypto.bytesMatch`.

## Referenced by

[[src/Std/_MOC]] · [[Std Crypto]] · [[architecture/STDLIB]]
