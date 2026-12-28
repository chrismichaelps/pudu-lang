---
type: module
path: "@root/lib/Std/App/Typed.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, http, validation, typed]
aliases: [Std App Typed]
---
# Std App Typed
## Purpose
A request read as a type the program declares, so a handler receives values it can trust and a client receives every problem with what it sent in one answer.
## Interface
`path`, `query`, `headers` and `body` — read one part of a request as a type. `request` — reads a type whose fields are the parts, each of a type of its own. `handling(answer)` — a route handler that receives the request already read, and refuses one that does not read before the handler runs.

`Refusal` — `Unreadable` for a body that is not what it claims, `Unsupported` for a body of a type nothing here reads, and `Mistaken` for values that are wrong, each with its locations.

`refused`, `problemOf` — the refusal as an HTTP answer, or as a problem the program can add to. `mistaken(place, expected, found)` — a refusal for a rule that spans fields.
## Governance and algorithm
**A field is read from the part it is written under.** A field named `query` is read from the query and from no other part, so a value moved between parts reaches nothing. A part a type does not name is not read.

**Every problem is reported together.** Values that are wrong in any part are gathered into one refusal, located by part and field, so a client corrects its request once. A list of problems is capped at a hundred so a large bad body does not produce an unbounded answer.

**The body is read by what the request says it is.** A JSON body is read as JSON. A form is read as a form. A media type with a `+json` suffix is read as JSON. Any other media type is refused as unsupported and the answer lists the accepted ones.

**A request without a body has no body to be the wrong type.** An absent body is read as absent, and a field that may be missing is an optional type.

**Repeated names have a rule.** A query field that is a list takes every value written under its name, and any other field takes the last. Headers are read by their names in lower case, so a header name is matched whatever its case in the request.

**Failures are answers with a stable shape.** An unreadable body is answered 400, an unsupported type 415, and wrong values 422 with an `errors` extension that maps each location to its reasons. The values sent are not repeated in the answer beyond the numbers the rules name.

**Parts are read from the request, not from the route.** Path parameters come from the route's matched parameters, and the rest from the message, so the same type can be read from a request in a test or a real one.
## Grill Log
- **Q:** Refuse at the first wrong field? **A:** No; all of them, together. _Rationale:_ a client that corrects one field per round trip is the cost this avoids. _Rejected:_ fail-fast.
- **Q:** Read a field from any part that has its name? **A:** No; from the part it is written under. _Rationale:_ a value that could arrive from the path or the body by name would have two sources and no way to say which one the handler meant. _Rejected:_ name-only lookup across parts.
- **Q:** Echo the values a client sent in the answer? **A:** No, beyond the numbers a rule names. _Rationale:_ an answer that repeats a password, a token or a personal value copies it into logs and caches. _Rejected:_ echoing the whole body.
- **Q:** Run the handler before the request reads? **A:** No; `handling` refuses first. _Rationale:_ a handler that has to check its own input repeats the check in every route. _Rejected:_ handler-side validation.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Problem]] · [[Std App Typed Texts]] · [[Std App Settings]] · [[Std Json Rules]] · [[Std Http Server Route]]
