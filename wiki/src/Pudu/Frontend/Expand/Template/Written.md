---
type: module
path: "@root/src/Pudu/Frontend/Expand/Template/Written.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, expand, template]
aliases: [Expand Template Written]
---

# Expand Template Written

## Purpose

Find the mistakes a template holds as it is written. A template is expanded wherever it is used,
so a mistake that is in the template itself would be reported at every use, or not at all when the
template is never used. This module finds those mistakes in the module that declares the template.

## Interface

```haskell
data Mistake = Mistake { mistakeSpan :: !Span, mistakeName :: !Text }

nameMistakes      :: Set Text -> Template -> [Mistake]
conditionMistakes :: Set Text -> Declaration -> [Mistake]
```

`nameMistakes` takes the names the module declares or imports: types, traits and templates. The
second argument of `conditionMistakes` is the set of trait names in scope.

### Governance

- **A name is judged where it is written.** A type name in a template body or parameter list must
  be a template parameter, the implementation's `Self`, the wildcard `_`, a prelude or wired-in
  type, a template the builtins provide, or a name the module knows. Anything else is a mistake.
- **A qualified name is left to the module it names.** Only a single segment is judged here.
- **`extends` against a trait is a mistake.** A bound or a condition compares a type with another
  type. Naming a trait there is refused, because a template is expanded from how types are written,
  before any implementation is known, so it cannot answer whether a trait is met.
- **Every written type is checked, used or not.** A template whose body is never instantiated still
  gets its mistakes reported.
- **The module reports, not this one.** This module only returns the mistakes and where they are.
  [[Expand Template]] turns them into diagnostics: `E2011` for an unresolved name, and `E1081` for
  a trait named in `extends`. The duplicate-name diagnostic `E2001` is reported there too, because
  it needs the set of declarations, not a single template.

### Linkage

- **Requires:** [[Expand Hygiene]] (template binders), [[Expand Names]] (type traversal),
  [[Builtin Templates]], [[Semantic Prelude]], [[Syntax Tree]].
- **Consumed by:** [[Expand Template]].

## Algorithm

For each template, collect every type it writes: parameter bounds and defaults, and the body or
each match arm. Judge each single-segment name against the given set. For each declaration that can
carry a bound or a condition, walk the written types and report every compared name that is a trait.

## Negative Logic (Prohibited Paths)

- No expansion or instantiation of the template.
- No judgement of a qualified name.
- No type checking of the template's body.

## Grill Log

- **Q:** Why check unused templates? **A:** A template is checked where it is written, used or not.
  _Rationale:_ otherwise a mistake waits for a use that may never come, and then appears at a call
  site far from the declaration. _Rejected:_ checking only expanded templates.

- **Q:** Should `extends` accept a trait when the trait is a marker that every type meets? **A:** No.
  The check does not know the implementations, so it refuses the spelling. The author writes the
  bound on the type, not the trait.

- **Q:** Where is `E2001` reported? **A:** In [[Expand Template]]. It needs every declaration of the
  module, and this module sees one template at a time.
