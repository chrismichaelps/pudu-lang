---
type: module
path: "@root/lib/Std/Auth/ClientProof.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, oauth, client]
aliases: [Std Auth ClientProof]
---
# Std Auth ClientProof
## Purpose
State how an application proves to a provider which application it is, when it asks the provider's token
endpoint for tokens.
## Interface
`ClientProof` holds one function that takes a request and the client identifier and returns the request with the
proof applied. `none()` proves nothing, `secretInHeader(secret)` proves with the `Authorization` header, and
`secretInBody(secret)` proves with a form field.
## Governance and algorithm
A provider states which of these it accepts when the application is registered, so the choice is made by the
registration and not by the request.

**An application that cannot keep a secret proves nothing.** `none()` returns the request unchanged. The proof
of such an application is the sign-in it began, which the sign-in flow checks through its state and verifier.

**The secret in the header uses HTTP Basic.** The client identifier and the secret are each percent-encoded
with the URL component rules, joined with a colon, and encoded as base64 in an `Authorization: Basic` header.
Encoding each part first keeps a colon or a space in either value from changing the pair.

**The secret in the body is appended to the form.** Any `Content-Length` header is removed, because the body
grows, and the secret is added as a `client_secret` field to the existing body. The header is recalculated by
the transport when the request is sent.

## Grill Log
- **Q:** Keep a `Content-Length` header when the secret is added to the body? **A:** No. The header is
  removed, because it would state the length of a body that no longer exists.
- **Q:** Percent-encode the identifier and secret before the header is encoded? **A:** Yes. A colon or space in
  either value would otherwise change where the pair splits.
- **Q:** Give a public application a secret? **A:** No. `none()` leaves the request as it is.

## Referenced by
[[src/Std/_MOC]] · [[Std Auth Oidc]] · [[Std Auth OAuth]] · [[Std Url]] · [[Std Http]]
