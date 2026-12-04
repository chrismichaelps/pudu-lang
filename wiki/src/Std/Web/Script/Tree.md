---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script/Tree.pudu"
fidelity: Active
tags: [module, stdlib, web, script, ast]
aliases: [Std Web Script Tree]
---

# Std.Web.Script.Tree

## Purpose and interface

The typed syntax tree for client-side JavaScript. It holds only data: sum types for expressions, statements, patterns, class and object members, and the record types that carry them. It has no rendering or validation logic, so both `[[Std Web Script]]` (the public constructors) and `[[Std Web Script Emit]]` (the renderer) depend on it without depending on each other.

Exports:

- Kind enums: `DeclKind` (`Const`, `Let`, `Var`), `FnKind` (`PlainFn`, `AsyncFn`, `GeneratorFn`, `AsyncGeneratorFn`), `MethodKind` (plain, async, generator, async generator, `Getter`, `Setter`), `LoopKind` (`OfValues`, `InKeys`, `AwaitOf`).
- Binding and member types: `Pattern` (`Bind`, `ArrayPattern`, `ObjectPattern`, `WithDefault`, `RestOf`, `Hole`), `Member` (object literal members), `ClassMember` (`ClassField`, `ClassMethod`, `StaticBlock`), `ArrowBody` (`Braced`, `Concise`), `Case`, `ImportSpec`.
- `Expr`: literals (string, int, float, BigInt, bool, null), templates and tagged templates, regex, array, spread, object, property and index access (optional forms included), calls and `new`, operators (`BinOp`, `Unary`, `UnaryNot`, `Update`, `AssignTo`, `Ternary`, `Sequence`), `Arrow`, `FnExpr`, `ClassExpr`, `Await`, `Yield`, and `RawExpr`.
- `Stmt`: declarations (`Decl`, `FnDecl`, `ClassDecl`), assignment and expression statements, blocks, `IfStmt`, `ReturnStmt`, loops (`WhileLoop`, `DoWhile`, `ForLoop`, `ForEach`), `Switch`, `Break`, `Continue`, `Labeled`, `TryStmt`, `ThrowStmt`, module forms (`Import`, `ExportDecl`, `ExportNames`, `ExportDefault`, `ExportAll`), the DOM helpers `ForEachAll`, `OnEvent`, `OnDelegated`, and `RawStmt`.
- `Listen` (`passive`, `once`, `capture`, `signal`), `Program` (`body`, `wrapped`, `isModule`), and `listen()`, which returns the record with every flag off and no signal.

## Algorithm and invariants

- The tree is closed over the kinds the renderer handles. A new variant is a compile error in the renderer's exhaustive `match` until it has an emission rule.
- Operator, update and assignment operators are stored as strings and checked by `[[Std Web Script Text]]` when rendered, so the tree can carry any spelling the checker accepts and nothing else.
- `Arrow` and `FnExpr` carry `Pattern` parameters, so destructured and default parameters are typed, not spelled in raw text.
- `RawExpr` and `RawStmt` are the only escape hatches. They pass text through unchanged and are checked only by `[[Std Web Script]]`'s `scriptElement` through the `</script` and `<!--` guard.
- `Program.wrapped` selects an enclosing function scope; `Program.isModule` selects `type="module"` and permits `import` and `export` at top level.

## Dependencies and consumers

No imports. Consumed by `[[Std Web Script]]` (type aliases `Expr`, `Stmt`, `Pattern`, `Listen`, `Program`), `[[Std Web Script Emit]]`, and `[[Std Web Script Page]]`.

## Resolved Grill Log

- **Q:** Why split the tree out of `Std.Web.Script` into its own module?
  **A:** The public constructors, the renderer and the tree together exceeded the 500-line source limit, and the renderer needs the tree without needing the constructors. Tree-only layering removes the cycle: constructors depend on the tree and the renderer, and the renderer depends on the tree and text checks alone. _Rejected:_ one module with the renderer inside it, and a renderer that imports the constructors.

- **Q:** Why model every statement and expression kind as a variant instead of keeping string fragments?
  **A:** A variant can only be built with the fields it needs, so a missing operand or a wrong statement shape is a type error in the caller. The renderer's `match` must cover every variant, so a new kind cannot be silently dropped. _Rejected:_ `Array[Str]` fragments, which accept any text and fail only in the browser.

- **Q:** Why does `listen()` default every flag off?
  **A:** A listener with no options must render with no options object, so the common `addEventListener(type, fn)` output stays short and an empty options record cannot change behavior. _Rejected:_ defaults chosen per call site.

## Referenced by

[[Std/_MOC]] · [[Std Web Script]] · [[Std Web Script Emit]] · [[Std Web Script Page]] · [[UsesWebScriptPort]]
