---
type: module
path: "@root/website/src/Api/Supabase/Carriage.pudu"
fidelity: Active
tags: [website, api, lessons, storage, network]
aliases: [website Api Supabase Carriage]
---
# Website Api Supabase Carriage

The network carrier for the storage calls. `over` builds a `Gateway` for a project address and a secret key. Each call becomes
an HTTPS request to the project address with the call's path and headers, and the key's headers added to it. The request has
a time limit from `Constants.Supabase`, follows no redirects, and is retried with backoff when a failure passes. A failure that
does not pass is reported with the reason the client gives.

Every request carries an `idempotency-key` header equal to its path. Each call stores something at an address of its own, so
making the same call twice leaves what making it once does, and a retry after a passing failure is safe.

`identity` writes the headers that say who is asking. The key is always sent as `apikey`. A key that does not begin with
`sb_secret_` is also sent as a bearer token, which is how the older service keys are authorised.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `over` | function | the gateway to a project, holding its secret key |
| `identity` | function | the headers that identify the caller |

## Invariants

- The secret key is held in a secret value and revealed only when a request is built.
- Every request has an idempotency key that is the call's path.
- The carrier follows no redirects, so a request cannot be sent to another host with the key.

## Grill Log

- **Q:** Why is the idempotency key the path? **A:** Each storage call names one address, so the path identifies the work. Two requests for the same path are the same request and the server treats them as one.
- **Q:** Why retry with backoff? **A:** A passing network failure during a large upload is common. Retrying the same call is safe, so the upload recovers without a person rerunning it.
- **Q:** Why does the key go in two headers for an older key? **A:** The older service keys were accepted only as bearer tokens, and the newer secret keys were accepted as API keys alone. Sending each in the form it expects covers both.

Resolved Grill Log: the carrier is the only code that touches the network, it holds the key in a secret value, and every request is safe to repeat.

## Referenced by

[[website LessonUpload]] · [[website Api Supabase Gateway]] · [[website Api Storage]] · [[website Constants Supabase]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
