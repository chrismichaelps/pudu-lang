---
type: module
path: "@root/src/Pudu/Foreign/Live.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, foreign, ffi, live, mobile]
aliases: [Pudu Foreign Live, Foreign Live Symbols]
---

# Pudu Foreign Live

## Purpose and interface

The symbol table of the live mobile run. It maps the six host function names of a mobile program to the addresses of the functions of [[pudu-live]], and it answers only while the run sets `PUDU_LIVE`. The symbol resolution of [[Foreign Call]] for the library `c` asks this table first, and falls back to the process's own symbols only when the table has no entry.

```text
liveSymbol :: Text -> IO (Maybe (FunPtr a))
```

The six names are `pudu_ui_apply`, `pudu_ui_wait`, `pudu_ui_event_detail`, `pudu_ui_event_word_count`, `pudu_ui_event_word` and `pudu_ui_event_text`. Any other name answers nothing, so the table never shadows a symbol of the program.

## Algorithm and invariants

- The table is a constant map from the six names to the addresses of the functions of [[pudu-live]], built once when the module loads. Each address is taken from the C side of the command, so the table holds no copy of the wire format.
- `liveSymbol` reads `PUDU_LIVE` once. It answers the table entry when the variable is set, and `Nothing` when it is not.
- A name outside the six answers `Nothing` whatever the environment holds.
- The table is consulted before the process's own symbols, so a run that sets `PUDU_LIVE` resolves the six names to the live functions and no others.

## Negative Logic (Prohibited Paths)

- No table entry without the environment. A program run without a live address resolves the six names as it does on any other run, which is to say, not at all, so a program cannot reach the live functions by accident.
- No lookup of the process's own dynamic symbols for these six names. An executable does not export its symbols on every platform, so a lookup there would succeed on one platform and fail on another.
- No other names. The table is not a general symbol registry, and it adds nothing to the library `c` beyond the six host functions.

## Dependencies and consumers

Depends on [[pudu-live]] for the addresses and on [[Foreign Call]] for symbol resolution. The run that sets `PUDU_LIVE` is [[Pudu CLI Live]].

## Resolved Grill Log

- **Q:** Why a table and not the process's own dynamic symbols? **A:** An executable does not export its own symbols on every platform, so `dlsym` on the program itself would find the six functions on one platform and miss them on another. A constant table gives the same answer everywhere, and it lets the names resolve only in a live run. _Rejected:_ exporting the symbols from the command, which would make the command's export list part of the live feature.
- **Q:** Why answer only while the variable is set? **A:** A program run by `pudu run` without `--live` has no screen to connect to. Resolving the names there would let the program listen on a port nobody asked for. With the variable absent, the program behaves as an ordinary program and its calls to these names fail at resolution.
- **Q:** Why ask this table before the process's symbols? **A:** The table holds the only correct binding for the six names during a live run. Asking it second would let a symbol of the same name, if one existed, take the call.

## Grill Log

- **Q:** Is the environment read on every lookup?
  **A:** No. `PUDU_LIVE` is read once per lookup of a listed name, and the address table itself is built once when the module loads.
- **Q:** What answers an unlisted name?
  **A:** `Nothing`, whatever the environment holds. Only the six host function names resolve.

## Referenced by

[[src/Pudu/Foreign/_MOC]] · [[pudu-live]] · [[Foreign Call]] · [[Pudu CLI Live]] · [[2026-12-14-live-mobile-run]]
