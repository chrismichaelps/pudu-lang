---
type: module
path: "@root/website/public/assets/pudu/stage/visible.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, stage, visibility]
aliases: [Pudu Visibility]
---

# Pudu Visibility

## Purpose

Holds each act of the pudu's choreography until the banner is on screen and the tab is visible, so nothing
plays in a hidden tab or while the banner is scrolled out of view.

## Interface

```text
watchVisibility(host)   returns a function that yields a promise, resolved once the host is on screen
                        and the document is visible
```

## Algorithm

An intersection observer on the host records whether it is on screen. A `visibilitychange` listener
re-checks the document. Each call to the returned function resolves at once when both conditions hold;
otherwise it queues a resolver. Every time the state changes to visible, all queued resolvers are released
together.

## Negative Logic (Prohibited Paths)

- No timers and no animation. The module only gates the start of an act.
- No cancellation. A queued act stays queued until the page is shown again.

## Grill Log

- **Q:** Why gate each act rather than pause running animations? **A:** The choreography starts acts in
  sequence. Holding before each act keeps the sequence intact and avoids cutting a running move short.
- **Q:** Why keep one observer rather than one per act? **A:** One observer on the host gives a single
  on-screen state that every queued act reads.

## Referenced by

website/_MOC · [[Pudu Moves]] · [[Pudu Place]]
