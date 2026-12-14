---
date: 2026-12-14
topic: target-triples
to_role: Implementer
status: COMPLETE
tags: [handoff, native, backend, toolchain, desktop]
---

# Handoff — Desktop target triples and settled ABI constants (#1190)

Role transitions: Architect (done, this page and [[Desktop Target Triples]]),
then Implementer. The Implementer owns the source, header and test files named
in the design and the wiki pages each one mirrors. A Language Architect review
and a Forensic Guardian wiki-parity review are required before merge.

## What is decided

- Settled constants: [[Pudu Sys Constants]] holds the tables; [[Backend Emit Foreign Settled]]
  decides which declarations are settled.
- Desktop targets: [[Backend Desktop Target]] holds the eight triples, the closed
  aliases and the four platform records.
- Toolchain: [[Backend Toolchain]] gains an optional desktop target; the guard and
  the candidate list are part of the cache key ([[Backend Toolchain Cache]]).
- Command line: [[Pudu CLI]] accepts `--native --target <triple>`.
- Checks: [[cross-targets]] and [[Backend Desktop Target Tests]].

## Next action

Implemented and covered by the gates above; the remaining action is independent review and merge of the pull request.
