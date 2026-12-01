---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Ledger.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.6
depth_status: MEDIUM
coupling: 0.5
interface_stability: 0.8
tags: [module, lifecycle]
aliases: [Lifecycle Ledger]
---

# Lifecycle Ledger

## Purpose

Explain an unresolved name that a removal ledger lists. A declaration removed from a library has no source to attach a marker to, so its removal is recorded as data in `lifecycle.json`. When a name fails to resolve, this module reads that data and rewrites the diagnostic as E3114, which names the release that removed the declaration and the replacement. [[architecture/API-LIFECYCLE]] defines the ledger; [[Compiler Program]] calls this module once per program. This module does not resolve names and does not judge uses.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `Removal` | record `{removalModule, removalName, removalDeprecated, removalRemoved, removalNote, removalUseInstead}` | one removed declaration: owning module, name, optional deprecation release, removal release, note, optional replacement path |
| `parseLedger` | `Text -> [Removal]` | the entries of a schema-2 `lifecycle.json`; empty for any other document |
| `explainRemoved` | `Maybe Source -> Map ModuleName Module -> Map ModuleName Source -> [Diagnostic] -> IO [Diagnostic]` | the diagnostics, with each matching unresolved-name diagnostic rebuilt as E3114 |

## Invariants

- Only a document whose `schema` is the number 2 and whose `removed` field is an array yields entries. Each array item needs `module`, `name` and `removed` text fields; an item missing one is dropped. `deprecated`, `note` and `useInstead` are optional.
- Only the diagnostic codes in [[Lifecycle Constants]] (`unresolvedCodes`: E2010, E2011, E2013, E3033) are candidates. Every other diagnostic is returned unchanged.
- The ledger is read only when at least one candidate diagnostic exists. A program whose diagnostics contain no candidate performs no file read.
- A rebuilt diagnostic keeps the original span and has the code `removedName` (E3114), severity error, and the message `<module>.<name> was removed in <release>`.
- The help text joins, with `; `, `deprecated since <version>: <note>` when `deprecated` is present and `use <path>` when `useInstead` is present. Empty parts are omitted.
- A ledger is never consulted for a diagnostic whose name is found in the written source. Matching is by the name written at the span, not by any resolved declaration.

## Negative Logic (Prohibited Paths)

- Does not run in the resolver or the checker. Those sites emit the unresolved-name codes unchanged.
- Does not read a ledger when the program compiles without errors, and does not alter any diagnostic outside the candidate codes.
- Does not guess a module when the written name has a qualifier that no import names. Such a diagnostic keeps its original code.
- Does not treat a read or parse failure as an error. A missing, unreadable or malformed ledger contributes no entries.

## Algorithm

1. If no candidate diagnostic exists, return the diagnostics unchanged.
2. Read the ledgers: `lifecycle.json` beside the first library root from `libraryRoots`, and `lifecycle.json` beside the `pudu.toml` found from the root source's directory by `findManifestRoot`. The library ledger comes first, then the package ledger. A missing file contributes nothing.
3. If the combined ledger is empty, return the diagnostics unchanged.
4. For each candidate diagnostic, find its source by the span's source name and its module by the owner of that source. Take the source text at the span, strip surrounding whitespace, and split it at its last dot into a qualifier and a name.
5. Choose the owners to try. A qualifier is matched against each import's alias, or against the last segment of the imported module name, and against the full imported module name. An empty qualifier tries every import of the module.
6. The first ledger entry whose name equals the written name and whose module is one of the chosen owners wins. The library ledger precedes the package ledger, so a library entry is preferred to a package entry for the same name.
7. Rebuild the diagnostic at the same span as E3114 with the help text above. A diagnostic with no match is returned unchanged.

## Edge Cases

- A qualified name whose qualifier names no import is not matched, even if the ledger lists the name under another module.
- An unqualified name is matched against every import of the module, so it may match an entry whose module the program imports under a different alias.
- The package ledger is read from the package directory only when a `pudu.toml` exists above the root source. A standalone program reads the library ledger only.
- A written span that is empty after stripping yields a name of empty text, which matches no entry because no ledger entry has an empty name.

## Depth

Medium: one parser over a fixed schema, a post-pass over finished diagnostics, and an import match. It reuses [[Lsp Json]] for parsing and [[Compiler Library]] and [[Compiler Manifest]] for the two file locations.

## Grill Log

- **Q:** Why a post-pass over finished diagnostics rather than a hook at the resolver and checker sites? **A:** The rewrite is one decision: a candidate diagnostic whose name a ledger lists becomes E3114. A hook at each site would repeat the same ledger lookup in every place a name can fail, and each copy would have to agree with the others on the candidate codes. One pass over the finished list keeps the rule in one place. The resolver and checker sites stay unchanged, and a success path never reads the ledger because the post-pass returns at its first check.
- **Q:** Why match on the name written at the span rather than on a resolved declaration? **A:** A removed name has no declaration to resolve to, so the diagnostic carries the failed lookup only. The diagnostic carries no structured name, so the written source text at its span is the only record of what the author typed. The qualifier is split from that text so the import match can use the author's alias.
- **Q:** Why read both the library ledger and the package ledger? **A:** The library ledger states removals from `Std` and `Ark`, which every program that imports them needs. The package ledger states a package's own removals for its users. Each is authoritative for its own declarations, so reading one and not the other would either miss a library removal or a package removal.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Compiler Program]] · [[Lifecycle Constants]] · [[Lifecycle Settings]] · [[Lifecycle Use]]
