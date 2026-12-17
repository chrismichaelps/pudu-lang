---
type: module
path: "@root/website/public/assets/pudu/stage/herd.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, stage, herd]
aliases: [Pudu Herd]
---

# Pudu Herd

## Purpose

Herd arithmetic for the pudus that share one banner edge: how many small pudus the edge holds beside a
large one, which companion is nearest, and which way one pudu should look toward another.

## Interface

```text
fawnsFor(stageWidth, bigWidth, littleWidth)   count of small pudus the edge holds
nearest(pudu)                                 nearest other pudu of the herd, or null
toward(pudu, other)                           -1 when other is left of pudu, otherwise 1
```

## Algorithm

`fawnsFor` removes the edge clearance at both ends and the large pudu's width plus the herd gap from the
stage width. It divides the remainder by the small pudu's width plus the gap, takes `FAWNS.fill` of that,
and clamps the result between zero and `FAWNS.most`. Distances use the horizontal middle of each pudu.

## Negative Logic (Prohibited Paths)

- No placement. Positions are chosen by the place module.
- No timing or animation; `toward` returns a direction and leaves the look to the moves module.

## Grill Log

- **Q:** Why does `fawnsFor` reserve room for the large pudu before counting the small ones? **A:** The
  small pudus must fit in what the large one leaves on the edge, so the count is taken from the free width
  after the large pudu and both clearances.
- **Q:** Which direction does `toward` give when two pudus share a middle? **A:** Right (1). Only a
  strictly smaller middle returns left, so equal positions produce one stable answer.

## Referenced by

website/_MOC · [[Pudu Place]] · [[Pudu Moves]]
