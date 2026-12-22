---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Expand/Template/Builtin.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.9
tags: [module, shallow, expand, template]
aliases: [Builtin Templates]
---

# Builtin Templates

## Purpose

The one catalogue of the templates the compiler provides without an import.

## Interface

### Signatures

```haskell
data BuiltinTemplate = BuiltinTemplate { builtinHeader :: !Text, builtinSummary :: !Text }
builtinTemplates :: Map Text BuiltinTemplate
isBuiltinTemplate :: Text -> Bool
```

### Governance

- The expander's name test, completion, hover and semantic tokens all read this catalogue. None holds a list of names.
- A test evaluates that every catalogued name is highlighted, completed and documented on hover, so a template added here appears in every editor surface without a second edit.

### Linkage

- **Requires:** [[Expand Template]].
- **Consumed by:** [[Expand Template]], [[Lsp Completion]], [[Lsp Hover]], [[Lsp Semantic Tokens]].

## Algorithm

`builtinTemplates` is a constant map keyed by template name. `isBuiltinTemplate` is a membership test on its keys.

## Negative Logic (Prohibited Paths)

- No second list of built-in template names in the expander, the completion provider, hover or semantic tokens.
- No template reachable as built-in that is absent from the catalogue.

## Depth

DEPTH 0.30 (SHALLOW by intent). It is a constant table and one membership test.

## Grill Log

- **Q:** Why one catalogue? **A:** Separate lists drifted: 20 of 39 built-in templates had no template highlighting in an editor. _Rationale:_ a single catalogue makes an omission a missing entry rather than a missing highlight. _Rejected:_ a test that compares four lists, because it still needs four edits per template.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]] · [[Lsp Completion]] · [[Lsp Hover]] · [[Lsp Semantic Tokens]]
