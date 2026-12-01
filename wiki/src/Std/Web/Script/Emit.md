---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script/Emit.pudu"
fidelity: Active
tags: [module, stdlib, web, script, emit]
aliases: [Std Web Script Emit]
---

# Std.Web.Script.Emit

## Purpose and interface

The renderer from `[[Std Web Script Tree]]` values to compact JavaScript text. It is the only module that turns the tree into text; `[[Std Web Script]]` calls it through `render`, `renderExprStr` and `renderStmtStr`.

Exports:

- `expression(&T.Expr) -> Str` renders one expression.
- `statement(&T.Stmt) -> Str` renders one statement.
- `program(&T.Program) -> Str` renders a program; a wrapped program is written as `(()=>{ ... })();`.

Tables (each a `const` `Map` keyed by a tree kind; a missing entry panics through `listed`):

- `DECL_WORDS`: `const `, `let `, `var `.
- `FN_WORDS`: `function`, `async function`, `function*`, `async function*`.
- `METHOD_WORDS`: the prefix before a method name (`async `, `*`, `async *`, `get `, `set `, or empty).
- `LOOP_WORDS`: the opening and the separator for `for`, `for ... in`, `for await ... of`.
- `STATEMENT_STARTS`: the prefixes that would make an expression statement read as a block, a function, a class, or `let[`.

## Algorithm and invariants

- Output is an `Array[Str]` of chunks threaded through each emitter and joined once in `expression`, `statement` and `program`.
- Every operator expression is written inside parentheses: `BinOp`, `Unary`, `Update`, `AssignTo`, `Ternary`, `Await`, `Yield`, and the `Sequence` form. Precedence therefore never depends on where the expression is placed in a larger one.
- `emitExprStmt` renders the expression once, then parenthesizes it when its text starts with one of `STATEMENT_STARTS`. Without this, `function(){}()` or `{a: 1}` at statement start would parse as a declaration or a block.
- A `TryStmt` with an empty catch keeps `catch {}` unless a finally exists, because a `try` needs one of the two clauses.
- Names go through `[[Std Web Script Text]]` (`binding`, `reference`, `key`, `dotted`, `memberKey`), so every identifier and property written here has been checked. Member access uses dot form only for identifier names and private names; any other name renders as `["quoted"]`.
- Negative integer and float literals render inside parentheses, so `x - -1` and `x--1` cannot merge.
- The renderer does not validate `RawExpr` or `RawStmt`; the breakout guard in `scriptElement` is the only check on that text.

## Dependencies and consumers

Depends on `[[Std Web Script Text]]`, `Std.List` (for `any` in the statement-start check), and `[[Std Web Script Tree]]`. Consumed by `[[Std Web Script]]`.

## Resolved Grill Log

- **Q:** Why parenthesize every operator expression instead of computing precedence?
  **A:** A precedence table has to match the browser's parser exactly, and one mistake changes meaning without an error. Parenthesizing each operator expression is correct for any nesting, at the cost of a few bytes. _Rejected:_ a precedence-aware emitter that adds parentheses only where needed.

- **Q:** Why render every kind through a `const` table instead of an `if` ladder?
  **A:** A table keyed by the kind is exhaustive by construction for the kinds it names, and a missing entry is a panic with the table's name rather than a silent wrong keyword. It also reads as data: one line per kind. _Rejected:_ `if`/`else` chains over kind values.

- **Q:** Why parenthesize expression statements that start like a block or declaration?
  **A:** An object literal or a function expression at the start of a statement parses as a block or a declaration, which changes meaning or fails. Checking the rendered text against a short list of starts is cheaper and exact for the forms the tree can produce. _Rejected:_ tracking the statement context through every emitter.

## Referenced by

[[Std/_MOC]] · [[Std Web Script]] · [[Std Web Script Tree]] · [[Std Web Script Text]] · [[UsesWebScriptPort]]
