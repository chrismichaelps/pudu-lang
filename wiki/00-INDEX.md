---
type: moc
tags: [moc]
---

# Pudu Wiki Vault

The vault is the source of truth for the [[Pudu Language]]. Implementation is a projection of these pages under [[FMCF Workflow]].

## Maps of Content

- [[architecture/_MOC|Architecture]] — purpose, vocabulary, maturity, and governance dashboard.
- [[domain/_MOC|Domain]] — canonical compiler and language concepts.
- [[grammar/_MOC|Grammar]] — sovereign syntax anchors for Haskell and Pudu.
- [[subsystems/_MOC|Subsystems]] — compiler bounded contexts.
- [[seams/_MOC|Seams]] — external and variable boundaries.
- [[decisions/_MOC|Decisions]] — durable architectural decisions.
- [[src/_MOC|Modules]] — 1:1 mirror of implementation source files.
- [[handoffs/_MOC|Handoffs]] — zero-loss role and session continuity.
- [[src/test-fixtures/_MOC|Test Fixtures]] — fixture modules compiled and run by the test suite.
- [[src/test/_MOC|Test Suite]] — compiler, evaluator, and harness test modules.
- [[src/examples/_MOC|Examples]] — example applications and programs.
- [[src/android/_MOC|Android]] — Android host sources.
- [[src/bench/_MOC|Benchmarks]] — benchmark harnesses.
- [[src/scripts/_MOC|Scripts]] — repository automation scripts.
- [[CHANGELOG|Changelog]] — temporal ledger of logic changes.

## Audits

- [[audits/2026-12-02-desktop-auth|Desktop authentication audit (2026-12-02)]] — OAuth, desktop session, vault store and Windows cookieless findings.

## Private Input Boundary

The local governance inputs are private and intentionally ignored. This vault contains their distilled engineering decisions and is the shareable source of truth. Do not copy or quote private input text into repository history.

## Public Documentation

The [GitHub wiki](https://github.com/chrismichaelps/pudu-lang/wiki) is the reader-facing projection
of the implemented language and tooling. This versioned vault remains normative for grammar,
semantics, architecture, ADRs, delivery, and module mirrors; public pages must link back rather than
invent a second specification.

## Link Policy

Every wiki link must resolve to a versioned page or declared alias. Maps of Content own exhaustive structural membership; each page's `Referenced by` section is a curated set of high-value inbound navigation, not a generated or exhaustive backlink index. Module dependency and consumer links remain explicit in mirrored module pages.

## Referenced by

[[architecture/_MOC]] · [[FMCF Workflow]]
