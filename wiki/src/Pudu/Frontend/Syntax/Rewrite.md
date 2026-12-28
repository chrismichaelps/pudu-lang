---
type: module
path: "@root/src/Pudu/Frontend/Syntax/Rewrite.hs"
fidelity: Active
domain: "[[src/Pudu/Frontend/Syntax/_MOC]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, syntax]
aliases: [Syntax Rewrite]
---

# Syntax Rewrite

## Purpose

Rebuild a tree by one step at each node. A pass states what it does to one expression, one type and one function, and this module carries that into every place the tree holds one.

## Interface

```haskell
data Rewriter f = Rewriter { onExpression, onType, onPattern, onFunction, under }
rewriteChildren :: Applicative f => Rewriter f -> Located Expression -> f (Located Expression)
rewriteDeclaration :: Applicative f => Rewriter f -> Located Declaration -> f (Located Declaration)
rewriteFunction :: Applicative f => Rewriter f -> Function -> f Function
rewriteFunctionBody :: Applicative f => Rewriter f -> Located FunctionBody -> f (Located FunctionBody)
```

- `rewriteChildren` rewrites what an expression directly holds and keeps its form and span. A pass calls it for every expression it does not replace.
- `onFunction` meets named functions, members and lambdas.
- `under names` answers the rewriter for what those bindings cover. A pass that follows scope records the names there; one that does not answers itself.

## Invariants

- Every syntax form is named, with no default case. A form added to the tree does not compile until its children are stated here.
- Effects run in source order.
- Every pattern goes through `onPattern`.
- A binding covers exactly what the resolver says it does: a statement covers the statements after it and the result, a pattern covers its own arm or body, and a parameter covers the parameters after it and the body. The value of a `let` is outside the name it introduces.
- The body of a template, a macro, a foreign block and a type declaration belongs to the pass that reads that declaration, so `rewriteDeclaration` answers them unchanged.

## Grill Log

- **Q:** Why one traversal for several passes? **A:** Macro expansion and template expansion each walked the tree by hand and ended with a case that left other forms alone. The template walk listed eleven forms of thirty-four, so a call to a shape-bounded function was an unknown name inside `if`, `match`, a loop or a lambda (#1451). The macro walk missed the value of a `break`.
- **Q:** Why no default case? **A:** A walk that lists forms is complete exactly when it lists every one, and a default case hides the one it lacks. This was stated and proved apart from this repository. Here the compiler reports the missing case.
- **Q:** Why state scope here? **A:** Template expansion listed the names each form binds beside the traversal and hid them in the whole form, so `let nameOf = nameOf[User](user)` did not find the function (#1452). Stated with the traversal, each part is given its own scope and a form cannot have one without the other.
- **Q:** Why is this apart from [[Syntax Walk]]? **A:** That one reads and answers a list with a flat stack; this one rebuilds the tree in the caller's effect. Neither can be written with the other without giving up one of those.
- **Q:** Why does [[Macro Substitution]] keep its own walk? **A:** It renames the names each pattern binds as it goes and gives every node the span of the call, so it changes the parts this module keeps.

## Referenced by

[[Macro Expansion]] · [[Expand Template]] · [[Expand Names]] · [[src/Pudu/Frontend/Syntax/_MOC]]
