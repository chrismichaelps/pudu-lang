---
type: module
path: "@root/src/Pudu/Lsp/SignatureHelp.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: SHALLOW
tags: [module, shallow, tooling, lsp]
aliases: [Lsp Signature Help]
---

# LSP Signature Help

## Purpose

The signature is the function type the checker gave the callee, which covers declared, imported, built-in, and trait methods alike; parameter names and documentation come from the index when the file declares the function. Labels are `name(parameters) -> result` with each parameter given as its range. An unclosed call is answered from a [[Lsp Repair|repaired copy]].

## Interface

```haskell
signatureHelpAt :: Analysis -> Int -> Json
```

## Governance

- Answers when the cursor is enclosed within argument parentheses of a function or method invocation.
- Determines the active parameter index by counting unnested commas between the opening parenthesis and the cursor.
- Answers `JsonNull` when the cursor is not in an invocation context.

## Algorithm

1. Trace backward from cursor offset to find an unmatched opening parenthesis `(`.
2. Identify the callee identifier immediately preceding the parenthesis.
3. Look up the callee's signature in `analysisProgramIndex` or `analysisResolution`.
4. Count commas at the same nesting depth between `(` and cursor.
5. Construct `SignatureHelp` containing `signatures` with parameter labels and `activeParameter`.

## Negative Logic (Prohibited Paths)

- No signature help inside string literals or comments.
- No guessing signatures for unknown callees.

## Grill Log

- **Q:** How are nested parentheses (e.g. `foo(bar(1, 2), baz)`) handled? **A:** The scanner tracks balanced parentheses, brackets, and quotes so the active parameter corresponds to the correct enclosing call.

## Referenced by

[[src/Pudu/Lsp/_MOC]] · [[Lsp Server]]

## Derive index contract (#458)

Strategy headers are explicitly non-callable in signature selection.

Resolved Grill Log: a declaration header cannot supply arguments for a call.

## Token-aware call scanning and imported parameter names

`findCall` scans the lexed token stream across `()`, `[]`, and `{}` so commas inside strings or nested delimiters never skew `activeParameter`. Parameter names are resolved from `analysisCallableParams` (both local and imported modules) before falling back to local source slicing. `activeParamInfo` exposes the active parameter's optional name and expected type for call-site completion.
