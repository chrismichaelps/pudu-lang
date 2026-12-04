---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Syntax/Walk.hs"
fidelity: Active
domain: "[[Pudu Syntax]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 0.5
interface_stability: 0.9
tags: [module, syntax]
aliases: [Syntax Walk]
---

# Syntax Walk

## Purpose

Name every expression a declaration holds, in source order, outermost first. The walk covers default parameter values, function and lambda bodies, statements, match guards and arms, aggregate members, derive and trait or impl members, and macro bodies. It is the single definition of "every expression" for the consumers that need one: [[Pudu Lint]] analyzes each expression once, and [[Lifecycle Use]] reads qualified values from the same list.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `declarationExpressions` | `Located Declaration -> [Located Expression]` | every expression the declaration holds, outermost first |

## Invariants

- Each expression is returned once, before the expressions nested in it. A consumer that matches on the outer form sees the parent before its children.
- Derive members are walked like ordinary members. A finding inside one is a finding in each instantiation the loop unrolls.
- A derive request and foreign or type declarations hold no expressions here, so they produce no entries.

## Negative Logic (Prohibited Paths)

- Does not rewrite, filter or classify expressions. Consumers decide what an expression means.
- Does not recurse on the host call stack. Pending work lives in an explicit list of work items, so deep nesting in source does not deepen the host stack.
- Does not walk types. Written types in signatures and fields are read by each consumer, because the lifecycle pass needs their qualifiers and the lint pass does not.

## Algorithm

1. Start with one declaration work item on the stack.
2. Pop the first item. Declarations, functions, statements, blocks and expressions expand into further work items, placed before the rest of the stack.
3. An expression item is emitted, then its children are pushed.
4. The walk ends when the stack is empty.

## Edge Cases

- An invalid expression, statement or declaration has no children and yields nothing for its branch.
- A `let ... else` statement contributes its value and its fallback block, in that order.
- A `comptime for` loop contributes its source and its body; the loop's unrolled copies are not expanded here.

## Depth

Medium: one work type, one expansion function per syntax category, and one traversal loop. The function bodies are direct mappings from syntax constructors to children, kept together so a new syntax form is added in one place.

## Grill Log

- **Q:** Why was the walk extracted from [[Pudu Lint]]? **A:** It had one consumer. Lifecycle use judgement needs the same answer to "every expression a declaration holds", and two private walks would drift: a form the lint pass visits but the lifecycle pass misses would be a use the warning never sees. One definition keeps both consumers on the same list.
- **Q:** Why an explicit work stack rather than recursion? **A:** Source nesting is bounded by the parser, but not by a small constant. An explicit stack keeps the host call stack flat however deep a declaration is nested, which matches the analyzer's existing requirement.

## Multi-index work (#534)

The walker visits the receiver and then each index of a `MultiIndexExpression`. Resolved Grill Log: lint findings inside indices must be reported like those in single indexing.

## Referenced by

[[Pudu Lint]] · [[Lifecycle Use]] · [[src/Pudu/Frontend/Syntax/_MOC]]
