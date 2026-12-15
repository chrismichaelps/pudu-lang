---
type: module
path: "@root/test-fixtures/stdlib/UsesJwtKeys.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, security]
aliases: [Uses Jwt Keys]
---

# Uses Jwt Keys

## Purpose and interface

Verifies a token and a key taken from the shapes a real identity provider publishes. The token was signed with a private key this fixture does not hold and the key is the public half, so verifying it shows the signature was not produced in this file.

## Grill Log

- **Q:** How can the fixture verify a token it cannot sign? **A:** The signature was made elsewhere and only the public key is held here, so a successful check is evidence the verifier works.

## Referenced by

[[00-INDEX]]
