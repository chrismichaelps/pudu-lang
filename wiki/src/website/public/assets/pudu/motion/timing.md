---
type: module
path: "@root/website/public/assets/pudu/motion/timing.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, motion, timing]
aliases: [Pudu Timing]
---

# Pudu Timing

## Purpose

Promise-returning animation and time for the pudu, plus the small random helpers the choreography uses.

## Interface

```text
play(element, frames, options)   animate and settle with the end state kept
to(element, transform, duration, easing)   animate from the current transform to one transform
wait(ms)                         resolve after a delay
between(low, high)               uniform random number
chance(probability)              true with the given probability
pick(items)                      one random item
```

## Algorithm

`play` animates with fill set to forwards. When the animation finishes it commits its end state to the
element's inline style and cancels the animation, so later moves never stack a lingering fill. A cancelled
or interrupted animation resolves quietly, so callers never see a rejection.

## Negative Logic (Prohibited Paths)

- No knowledge of the pudu's parts or of the banner. Callers name the element.
- No visibility check. Whether an act may run belongs to the visibility module.

## Grill Log

- **Q:** Why commit the style before cancelling an animation? **A:** Cancelling alone drops the pose.
  Committing keeps it as the element's own style, so the next move starts from where this one ended.
- **Q:** Why does an interrupted animation resolve instead of rejecting? **A:** A new move can cut off an
  older one at any time. Resolving keeps the choreography's sequence running without a catch at each step.

## Referenced by

website/_MOC · [[Pudu Moves]] · [[Pudu Place]]
