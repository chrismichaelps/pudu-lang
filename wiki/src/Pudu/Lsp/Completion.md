---
type: module
path: "@root/src/Pudu/Lsp/Completion.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: SHALLOW
tags: [module, shallow, tooling, lsp]
aliases: [Lsp Completion]
---

# LSP Completion

## Purpose

Provide completions that depend on where the cursor is. A match pattern offers constructors of the
checked subject type, a type position offers type parameters and visible types, and `value.` offers
the fields or methods of the value. Ordinary value positions retain bindings in scope, declarations,
imports, the everyday prelude, keywords, and built-in types. `completionRepaired` answers from a
[[Lsp Repair|repaired copy]] when the written text has no types.

Inside an implementation's body, outside every member body, completion answers [[Lsp Impl Members]] first: the trait's unwritten members. Keyword completion also offers the contextual `derive` and `derives`.

## Interface

```haskell
completionAt       :: Documents -> Json -> Json
completionRepaired :: (Text -> IO Analysis) -> IO [Text] -> Documents -> Json -> IO Json
```

`completionRepaired` takes the compile used for repairs and the module catalog for the document's
source root; the catalog is run only when the cursor is at an import site.

## Governance

- After a dot, completion offers the receiver's fields, then the methods it carries. Fields come
  from [[Lsp Shapes]] by the receiver type's canonical identity, with its type arguments
  substituted into each field's declared type; a `mut` field's detail says `mut`. References are
  unwrapped and aliases arrive expanded by the checker.
- Methods come from the methods the program's modules declared (`analysisMethods`), by the owners
  [[Lsp Method Owner]] names — the ones the checker looks a call up under, and the ones definition
  reads: a nominal type's methods including inherited trait defaults, a
  `dynamic` trait's members, an applied type's head, and for a type parameter the members of the
  traits its bounds and `where` clauses name. A bound's trait is found by how this module can write
  it: its own trait, a selectively imported one, or through an import's qualifier. A wired-in type
  also has the methods its runtime provides. Details are the checker's schemes; a method two traits
  provide is offered once.
- In a match pattern, completion offers only constructors belonging to the checked subject's sum,
  excluding variants already covered by an unguarded irrefutable sibling arm, plus `_`.
- In a record literal, where a field's name is written, completion offers the fields of the type
  the literal's path names — found through the imports the way a use of the path resolves, by
  canonical identity — less those the literal already sets, each with its declared type and `mut`.
- In a type position, completion offers lexical type parameters, visible types, usable module
  qualifiers, and built-in primitive types.
- In an import position, completion offers whole module paths from [[Lsp Import Completion]]: the
  server's on-disk catalog plus the modules the program already reached. Inside comments and quoted
  text, completion offers nothing. An interpolation's hole completes as the expression in it: the
  hole is found by [[Lsp Quotation]], and the expression is read from the text with the string
  written over, so its names and members are the ones the program has at that position.
- A receiver in an unfinished construct (`if xs.`, `match xs.`, `for x in xs.`, `(xs.`) is typed
  from a text with that expression alone on its line ([[Lsp Repair]] `aloneOnLine`), so the members
  of `xs` are offered without the rest of the construct being written.
- Items keep the order they were found in when an editor sorts: an item with no rank of its own is
  given its position as `sortText`, so the nearest binding comes before the prelude and a sum's
  variants come as declared, `_` last. Import paths carry their own rank.
- Completion is triggered by `.`, `{`, and `,`. A request triggered by `{` or `,` is answered only
  in an import's selection or a record literal's fields, where a list of names starts; anywhere
  else a brace opens a block and a comma separates arguments, and it is answered with nothing.
- The context is computed once per request from the written document and dispatched on; an import
  site is answered before any repair is attempted, because no repair makes an import path parse.
- In other positions without a preceding dot, completion offers documented symbols, language keywords, and built-in primitive types.
- Bindings in scope come from resolution's [[Scope Index]] at the cursor: a `let` in an ended
  block, another arm's pattern names, and a closure's parameters outside it are absent, and an inner
  shadow is offered instead of the outer binding. They are read from the written text whenever it
  resolved — it does while the name being typed is unknown — and from a repaired copy only when it
  did not parse. Type details come from the repaired copy only before the offset where the two
  texts agree.
- Module qualifiers come from the parsed imports (`importQualifiers`): `import M` binds the last
  segment of `M` (`moduleQualifier`, the rule resolution and evaluation use), `import M as N` binds
  only `N`, and `import M { a }` binds no qualifier, only its items. Whitespace, comments, and line
  breaks inside an import are the parser's business. The written text's tree is asked first; while
  it does not parse, the repaired copy's, whose imports are the same. `Lib.Tools.` is a path, never
  a qualifier.
- A name a selective import brought in is described by the module it was selected from, whatever
  other module declares the same name and whatever the import order.
- `completionRepaired` repairs only when the written analysis lacks the fact the position needs:
  a member site's receiver type, a pattern position's subject type, or any types for a name. It
  tries, in order, the text without the member or word, without the line, ended at the cursor with
  its brackets closed, and the same with other broken declarations blanked; a pattern position
  replaces the unfinished arm with a placeholder arm. [[Lsp Repair]] takes the first candidate that
  answers.
- A name the compiler generated (`generatedName`, [[Syntax Name]]) is never offered.
- Completion responses are pure functions of the stored compiler analysis.

## Algorithm

1. Locate cursor position and ask the syntax/token context query first. Pattern, import, comment, and
   quoted-literal contexts take precedence over a textual dot inside them.
2. Otherwise, if [[Lsp Receiver]] finds a member site: a receiver that is one name an import binds
   offers that module's exports; any other receiver offers the fields and methods of the type the
   checker gave the whole receiver expression.
3. If syntax proves a match-pattern position, use the checked subject type and canonical visible-sum
   facts to produce variants spelled according to the root module's imports.
4. If syntax proves a type position, produce scoped type parameters and visible type names.
5. If tokens prove an import site, offer module paths with an edit replacing the written path; if tokens prove comment
   text, return no code candidates. Quoted text is decided by [[Lsp Quotation]]: a hole completes as its expression,
   any other place in a string returns no candidates.
6. Otherwise return documented symbols from `analysisProgramIndex` merged with language keywords and primitive types.

## Negative Logic (Prohibited Paths)

- Do not suggest member methods when the cursor is not following a dot accessor.
- Do not guess member names when the receiver type is unknown or untyped.
- Do not find the receiver from the character before the dot or type it by a point query.
- Do not select local bindings by declaration offset; visibility is resolution's frames.
- Do not find a record's fields by the type's basename or by slicing its declaration's text.
- Do not read imports from text lines, and do not treat a full module path or a selective import as
  a qualifier.
- Do not offer constructors from unrelated sums or suppress a constructor because a guarded or
  refutable pattern mentioned it.
- Do not offer ordinary value keywords in a proven pattern or type position.

Built-in template names offered by completion are read from [[Builtin Templates]]; the list is not held here.

## Grill Log

- **Q:** Why include keywords and primitive types in completions? **A:** Editor completion lists without language keywords feel incomplete and force users to type keywords manually.
- **Q:** Which keywords are offered? **A:** Every keyword a program can write, from `module` and `as` to `async`, `await`, `with`, `scope`, `comptime`, `macro`, and `null`. _Rationale:_ the list had fallen behind the lexer, so completion never suggested half the language. `task` and `spawn` stay out: they are lexed only so the parser can refuse them with a way forward (#366). _Rejected:_ deriving the list from every lexer keyword, which would offer the reserved ones.
- **Q:** Why does pattern completion depend on checked types rather than constructor spelling?
  **A:** Different sums may use the same variant name, imports may qualify it, and generic subjects
  preserve their nominal owner. _Rationale:_ the type checker already resolved the exact subject;
  using that identity prevents unrelated variants from leaking into the list. _Rejected:_ searching
  every documented name for constructor-shaped entries.
- **Q:** Let the syntax context decide impl bodies? **A:** No; a body at member level holds only members, and the context classifier reads `Type {` as a record or type position.
- **Q:** Offer `derive`/`derives` though they are not keywords? **A:** Yes; a declaration is where they begin.

## Tuple parts and array items (#1408, #1409)

Completion offers `first` and `second` for a tuple, with the type of each part, and offers no part for a tuple shorter than the name (#1408).

## Referenced by

[[src/Pudu/Lsp/_MOC]] · [[Lsp Server]] · [[Lsp Import Completion]]

## Derive index contract (#458)

Strategy headers are excluded alongside member-only entries from file and selected-import binding candidates.

Resolved Grill Log: documented strategies do not become value or type bindings.

## Call-site argument completion

Inside an open call (`(` or `,`), `scopeCompletions` queries `activeParamInfo` and boosts type-compatible bindings to the top (with `preselect: true` on exact type and name matches), synthesizing `&local` borrow suggestions whenever the active parameter expects `&T`.
