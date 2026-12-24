---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduRefusal.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, refusal]
aliases: [Android Refusal]
---

# PuduRefusal

## Purpose and interface

The one place that sends `UNAVAILABLE` (111) from the Android host. The event tells the program that a request it made cannot be served. The program decodes it with [[Std Mobile Unavailable]]. Other host classes send refusals through `send` and do not build the event themselves: [[PuduFence]], [[PuduJob]], [[PuduCapture]], [[PuduHardware]] for Bluetooth and torch, and [[PuduCommerce]] for purchases.

```java
final class PuduRefusal
static final int UNAVAILABLE = 111;
static void send(request, tag, subject, reason)
```

`send` takes the request's wire name, the request's tag, the subject as text, and the reason. It sends one event whose tag is the request's tag, whose detail word is the reason code, and whose text is the wire name, a tab, and the subject.

## Behaviour

- Reason codes: 1 `Unsupported`, 2 `NotAllowed`, 3 `Declined`.
- Request wire names: `geofence`, `background-task`, `screen-capture`, `purchases`, `bluetooth` and `torch`.
- A request with no tag is sent with tag 0.
- The event goes out through [[PuduBridge]], as the other host events do.

## Invariants

- Every refusal from the Android host names one of the six wire names and carries one of the three codes.
- The text is always the name, one tab, and the subject. The decoder splits it at the first tab.
- The codes and names here match the constants in [[Std Mobile Unavailable]].

## Negative Logic

- No decision about whether a request is refused. The caller chooses the reason, and `send` only reports it.
- No second event for one request. A caller sends one refusal per request it could not serve.

## Dependencies and consumers

Depends on the event path of [[PuduBridge]]. Called by [[PuduFence]], [[PuduJob]], [[PuduCapture]], [[PuduHardware]] and [[PuduCommerce]]. Program side: [[Std Mobile Unavailable]]. The event kind is listed in [[Std Mobile Events]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why one sender rather than each class writing its own event? **A:** The names and codes would then be written in five places. A mistake in one of them would produce a refusal that the decoder answers None for, and the program would lose the reason. One sender keeps the table in one file.
- **Q:** Why does the subject follow a tab after the name? **A:** The wire names contain no spaces and no tabs, so the first tab separates the name cleanly even when the subject has spaces.

## Referenced by

[[src/android/_MOC]] · [[PuduBridge]] · [[PuduFence]] · [[PuduJob]] · [[PuduCapture]] · [[PuduHardware]] · [[PuduCommerce]] · [[Std Mobile Unavailable]]
