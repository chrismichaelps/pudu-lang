---
type: module
path: "@root/website/src/Api/Supabase/Gateway.pudu"
fidelity: Active
tags: [website, api, lessons, storage]
aliases: [website Api Supabase Gateway]
---
# Website Api Supabase Gateway

The seam between the storage calls and the network. `Call` is one request to the project, given by its method, its path under
the project's address, its headers and its content. `Answer` is what the project said: a status code and the content as text.

`Carrier` is a function from a call to an answer or to a reason there is none. `Gateway` holds one carrier, and `call` sends a
call through it. Because the carrier is a value, a test can give the storage calls a stub that records each call and answers
from a list, and the upload program gives them the real network carrier from [[website Api Supabase Carriage]].

`succeeded` answers whether the status is in the range 200 to 299.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Call` | record | one request to the project |
| `Answer` | record | the status and content the project returned |
| `Carrier` | type | a function that sends a call and answers, or gives a reason |
| `Gateway` | record | the carrier the storage calls go through |
| `call` | function | sends a call through the gateway |
| `succeeded` | function | whether an answer is a success status |

## Invariants

- Every storage call passes through `call`, so a stub gateway sees every request the upload would make.
- `succeeded` is true only for statuses from 200 to 299.

## Grill Log

- **Q:** Why a carrier value and not direct network calls? **A:** The upload must be tested without a project. A carrier value lets the tests record each request and give each answer in turn.
- **Q:** Why keep the answer as text and not parse it here? **A:** Only the storage calls know what the body means. The parsing stays with the call that reads it.

Resolved Grill Log: the gateway is a single function value, so the storage logic is tested with stubs and the network stays in one module.

## Referenced by

[[website Api Storage]] · [[website Api Supabase Carriage]] · [[website Service Lessons Storing]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
