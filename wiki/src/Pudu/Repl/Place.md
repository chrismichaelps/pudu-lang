---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Place.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Repl Place]
---

# Repl Place

## Purpose

Keep the reports of a prompt entry on the entry. An entry is compiled inside a larger text that holds the session's earlier source, and the text put after an entry can make the compiler notice a problem at a place the reader did not write. This module moves such reports to where the entry ends, so the reader sees each one beside what was typed.

## Interface

### Signatures

```haskell
data EntryRegion = EntryRegion { regionStart :: !Int, regionText :: !Text, regionLast :: !Bool }
placeReports :: Source -> EntryRegion -> [Diagnostic] -> [Diagnostic]
```

### Behaviour

- A report is misplaced when its span starts after the end of the entry's text, and either nothing the reader wrote follows the entry (`regionLast`) or the report is a parser report (code prefix `E1`).
- Misplaced reports are replaced by one: only the first is kept, and it is given a zero-width span at the end of the entry through `withSpan`.
- Every other report keeps its place. A report about a declaration that stands after the entry, while the reader's own text still follows, is about that declaration and is not moved.
- Regions are read from the entry's start, so an entry that is one line in a longer buffer is positioned by its own offset.

## Grill Log

- **Q:** Why keep only the first misplaced report? **A:** An entry that stops too soon is noticed at the text put after it, and what follows the first such report is the parser going on from the same place. Later reports repeat the same defect. _Rationale:_ one defect is reported once, at the place the reader can act on. _Rejected:_ keeping every misplaced report.
- **Q:** Why leave a declaration's report where it is? **A:** The declaration is written by the reader and stands after the entry, so its report is about its own text. Moving it would attribute it to an entry that did not cause it. _Rationale:_ a report names the text that caused it. _Rejected:_ moving every report after the entry.
- **Q:** Why are parser reports moved even when text follows? **A:** A parser report after the entry means the entry ended early, which the next text exposes; it is not a fault of the text after it. _Rationale:_ the reader's attention goes to the entry that stopped. _Rejected:_ treating all parser reports as the following text's.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Repl Session]] · [[Diagnostic]]
