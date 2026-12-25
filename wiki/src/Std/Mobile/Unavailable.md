---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Unavailable.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, refusal]
aliases: [Std Mobile Unavailable]
---

# Std Mobile Unavailable

## Purpose and interface

Pure decoder of refused requests. A host that cannot serve a request reports `View.Unavailable(reported, code, text)`, which is event kind 111. `reported` is the request's tag, or 0 for a request that has no tag. `code` gives the reason. `text` holds the request name, a tab, and the subject of the request. The host sends the raw words; this module turns them into typed values. The host side is [[PuduRefusal]].

Exports:
- `type Request = Geofence | BackgroundTask | ScreenCapture | Purchases | Bluetooth | Torch`: the requests a host can refuse. Their wire names are `geofence`, `background-task`, `screen-capture`, `purchases`, `bluetooth` and `torch`.
- `type Reason = Unsupported | NotAllowed | Declined`: `Unsupported` is code 1, the device, system version or build has no such service. `NotAllowed` is code 2, a permission is missing. `Declined` is code 3, the system refused this request.
- `type Refusal = { reported: UInt32, request: Request, subject: Str, reason: Reason }`: one decoded refusal.
- `refusalOf(reported: UInt32, code: UInt32, text: Str) -> Option[Refusal]`: decodes one refusal. Answers None for a code or a name the module does not know.

Both lookups are const maps: one from code to reason, and one from wire name to request.

## Behaviour

- `refusalOf` splits `text` at its first tab. The part before the tab is looked up as a wire name. The part after it is the subject, kept as the host wrote it.
- A code outside 1, 2 and 3 answers None. A name outside the six wire names answers None.
- `reported` is copied into the refusal unchanged, including 0.
- The event reaches the program through [[Std Mobile Events]], which decodes kind 111 into `View.Unavailable`. Programs match on `refusalOf` to read the reason.

## Invariants

- Each request has one wire name, and each reason has one code.
- The codes and wire names are the ones the hosts send. The Android host sends them from [[PuduRefusal]].
- Decoding never guesses. An unknown code or name answers None rather than a default reason or request.

## Negative Logic

- No failure flag on each request. One event carries every refusal.
- No separate event for an empty answer. An answer with no entries is still an answer, and a refusal is never used to mean an empty answer.
- No reason for an unknown code. The module does not map an unknown code to the nearest reason.

## Dependencies and consumers

Depends on the `Unavailable` constructor of [[Std Mobile View]] and the kind 111 decoder of [[Std Mobile Events]]. Its host side is [[PuduRefusal]], which sends the event. Consumers are the programs that handle refusals from [[Std Mobile Geofence]], [[Std Mobile BackgroundTask]], [[Std Mobile ScreenCapture]], [[Std Mobile Purchases]], [[Std Mobile Bluetooth]] and [[Std Mobile Torch]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why one event for all requests rather than a failure flag on each? **A:** The existing answers keep their shape. A flag on each request would change every answer that a request already has. A store that is not linked answers a refusal, while an empty product list is an answer with no entries, so the two stay apart.
- **Q:** Why raw words in the event and a decoder in the module? **A:** The same as `GeofenceEvent` and `Transition`. The host sends words, the module turns them into types, and the host needs no knowledge of the types.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]] · [[Std Mobile Events]] · [[PuduRefusal]] · [[Std Mobile Geofence]] · [[Std Mobile BackgroundTask]] · [[Std Mobile ScreenCapture]] · [[Std Mobile Purchases]]
