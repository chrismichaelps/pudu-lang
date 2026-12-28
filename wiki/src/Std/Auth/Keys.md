---
type: module
path: "@root/lib/Std/Auth/Keys.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, keys, jwks]
aliases: [Std Auth Keys]
---
# Std Auth Keys
## Purpose
Hold the keys a provider publishes, read them from a published key set, and verify a token against the key it
names, renewing the set when a token is signed with a key the set does not hold.
## Interface
`KeySet` wraps a `Renewed` value of public keys. `Sender` is the function that carries a request to the provider.
`TokenError` names three failures: `Unavailable(why)`, `UnknownKey` and `Refused(Jwt.JwtError)`. `terms()` gives
the renewal policy, `from` builds a key set from a loader, and `at(address, sender)` builds one that fetches a
published address. `parse` reads a key set document, `fetch` reads one over a sender, `verify` and `verifyNow`
check a token, and `explain` says why a token was not believed.
## Governance and algorithm
**Keys are fetched when first needed and renewed on a schedule.** The renewal policy in `terms` keeps a fresh key
set for an hour, keeps the last good one for a day when the provider cannot be reached, and asks for a new one
at most once every half minute whatever tokens arrive. A provider that replaces its keys is therefore followed
without every token causing a request.

**Only keys meant for signing are read.** A key whose `use` is present and is not `sig` is left out. A key is read
by its `kty`, and for an elliptic curve by its `crv` too: RSA, P-256 on EC, and Ed25519 on OKP are the families the
module knows. Any other family is skipped. An RSA modulus shorter than 256 bytes (2048 bits) is refused. P-256
coordinates and Ed25519 points must each be exactly 32 bytes.

**A key that the token names is the only one tried.** A token carrying a `kid` selects the key with that identifier
from the current set. When that fails, the newer set is asked for once, so a rotated key is found without a restart.
A token with no `kid` is decided only when the provider publishes exactly one key; otherwise it is `UnknownKey`.

**A key set with no usable key is refused.** `parse` returns an error when the document is not JSON, when it has no
list of keys, or when no entry is usable. The fetch answers an error for any status other than 200.

**The distinction between cause and token is kept.** `Unavailable` means the keys could not be had, which says
nothing about the token. `UnknownKey` and `Refused` are failures of the token itself.

## Grill Log
- **Q:** Fetch the key set on every token? **A:** No. The set is held under a renewal policy, and a new set is asked
  for only when a token names a key the held set lacks, at most once per half minute.
- **Q:** Read keys meant for encryption? **A:** No. Only keys with no `use` or `use` equal to `sig` are read.
- **Q:** Accept an RSA key shorter than 2048 bits? **A:** No. Such a key is left out of the set.
- **Q:** Choose a key for a token without a `kid` when there are several keys? **A:** No. The token is `UnknownKey`,
  because no key can be shown to be the right one.
- **Q:** Report a key-retrieval failure as a token failure? **A:** No. It is `Unavailable`, which the bearer
  check answers as a service failure.

## Referenced by
[[src/Std/_MOC]] · [[Std Auth Bearer]] · [[Std Auth Oidc]] · [[Std App Jwt]] · [[Std Concurrent Renewed]] · [[Std Http Client]]
