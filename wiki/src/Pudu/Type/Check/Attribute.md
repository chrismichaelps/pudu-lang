---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Check/Attribute.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Attribute]
---

# Type Check Attribute

## Purpose

Check declared attributes for [[Type Check]]. `checkAttributes` requires every attribute on a type, field or variant to name a declared attribute, with arguments matching in count and literal kind. Inside a derive definition it also requires every `has`, `attributeOr`, `uniqueName` and `literal` read to name a declared attribute, and to expect the kind it is declared with. A `Field` argument is read against the type of the field it annotates, through [[Type Field Literal]]. The declarations come from `declaredAttributes` in [[Type Env]].

## Interface

`checkAttributes` takes one module's declarations and the program's `declaredAttributes` map, and answers its diagnostics.

### Governance

- An undeclared attribute is `E3104` "unknown attribute @name", with the nearest declared name as help.
- An argument count or literal kind mismatch is `E3105` at the argument.
- Inside a derive definition, `has("name")` or `attributeOr("name", fallback)` on an undeclared name is `E3104` at the name.
- Literal kinds are `Str`, `Int`, `Float` (an integer literal is accepted), `Decimal`, `Bool`, `Char` and `Field`.
- A `Field` argument is refused with `E3105` at the literal when [[Type Field Literal]] answers `Unfit` for the field's type, "cannot give a field of type T this value".
- Inside a derive definition, `attributeOr` must read an attribute declared with exactly one argument and a fallback of its kind; `Str` reads the written form of any kind. A fallback of type `Never` stands for any kind. `uniqueName` needs one argument and `literal` needs a `Field` attribute. A mismatch is `E3105` where the derive is written, whether or not a type uses it.

Lifecycle attributes are the only attributes admitted on functions, traits, trait members, impls and their methods, macros, foreign libraries and module headers. Each such declaration accepts only attributes whose declaring module is `Std.Lifecycle`; any other attribute there is `E1064` "attribute not admitted here", reported by this checker. The reserved names and the owner test live in [[Lifecycle Constants]].

## Invariants

- Declarations are program-wide: the map is the union over the loaded modules and the exported declarations of the program's interfaces.
- A conflicting redeclaration is reported by formation (`E3106`); this check reads the earlier parameters.

## Negative Logic (Prohibited Paths)

- Does not check attribute values beyond their literal kind and, for `Field`, their fit to the field's type.
- Does not check attributes written on an attribute declaration; that is `E1064` in the declaration checker.
- Does not warn about declared attributes that no derive reads.

## Algorithm

For each attribute on a declaration, look up its name in `declaredAttributes`. If absent, report `E3104` with the nearest declared name. If present, compare argument count, then each argument's literal kind against the declared parameter. Derive bodies are scanned for `has`, `attributeOr`, `uniqueName` and `literal` calls whose first argument is a string literal, and each literal is looked up the same way. The kind each read expects is then matched against the declaration, and a `Field` argument against the field's type.

## Edge Cases

- A misspelled attribute on a field gets the nearest name as its help; a fixture pins this (see [[src/test-fixtures/attributes/UnknownAttribute]]).
- A read whose name is not a literal cannot be checked here and is left to evaluation.

## Depth

Shallow: one lookup per use, one comparison per argument.

## Grill Log

- **Q:** Why are declarations visible across the whole program? **A:** A derive's attributes are written in modules that import the derive's trait, not its declaring module; every module the program loads is in scope, which matches how derives themselves are found.
- **Q:** Why suggest the nearest name? **A:** A misspelled attribute is the common case; naming the intended one fixes it at once.

## Referenced by

[[Type Check]] · [[Type Env]] · [[Type Formation]] · [[Derive Design]] · [[Lifecycle Constants]] · [[grammar/pudu]] · [[src/test-fixtures/attributes/UnknownAttribute]] · [[Type Field Literal]] · [[Derive Member Names]] · [[src/test-fixtures/attributes/DefaultMisfit]] · [[src/test-fixtures/attributes/MisreadKind]]
