---
type: moc
tags: [moc, module, frontend]
---

# Frontend Module Map

- [[Token]] — closed keyword/symbol vocabulary with lossless token and trivia values.
- [[Lexer Facade]] — total public tokenization and diagnostics boundary.
- [[src/Pudu/Frontend/Lexer/_MOC|Lexer modules]] — strict traversal plus modular trivia, identifier, number, symbol, and quoted scanners.
- [[Macro Expansion]] — hygienic expansion of macro calls before name resolution.
- [[Macro Expansion Spec]] — executable hygiene, lambda traversal and derive surface evidence.
- [[Expand Template]] — compile-time template, extends, and type-algebra expansion before resolution.
- [[Expand Names]] — the names a type or a function reads from around it, found and replaced by one traversal.
- [[Template Hygiene]] — rewrites exported template and type names to their declaring module so importers resolve them the same way.
- [[Builtin Templates]] — the one catalogue of templates the compiler provides without an import.
- [[Expand Template Rest]] — pure helpers splitting a tuple against one `..` in a template condition.
- [[Expand Template Written]] — mistakes a template holds as it is written: unresolved names, and `extends` against a trait.
- [[Shape Key]] — position-free key of a record shape, used to name nested shapes.
- [[Deep Template Spec]] — `DeepOptional` and `DeepRequired` through array fields, single `Option` wrapping, and round trips.
- [[Std Types Gaps Spec]] — `T[K]` inside a conditional in field comprehensions, and the `Std.Types` gap templates giving their documented types.
- [[Mut Field Pattern Spec]] — `mut` fields in conditional-type record patterns: `infer` and `_` match, record patterns name every field, immutable fields never match.
- [[Syntax]] — untyped recovery-capable surface API.
- [[src/Pudu/Frontend/Syntax/_MOC|Syntax modules]] — located values, segmented names, and the recursive data-only tree.
- [[Parser]] — public parsing boundary producing a recovered module and its diagnostics.
- [[Parser Derive Spec]] — derive syntax, structural duplicates and bounded recovery evidence.
- [[src/Pudu/Frontend/Parser/_MOC|Parser modules]] — strict bounded state plus name, type, pattern, expression, import, binding, block, function, generic, type-declaration, trait, and orchestration grammar.

## Referenced by

[[src/Pudu/_MOC]] · [[Frontend]]
