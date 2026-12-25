---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Qualified.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Qualified]
---

# Eval Vm Tagged Qualified

## Purpose and interface

Layer 1 lookup of a function or a constant written as `Owner.name`, where `Owner` is a module or a type. It
imports [[Eval Env]] for the name lookup, [[Eval Value]] for the value, and the declared-owner rule that maps a
type name to the built-in type it shares.

| Function | Role |
|---|---|
| `namesOwner` | whether a name is spelled as a module or a type is, that is, starts with a capital letter |
| `qualifiedName` | the path `Owner.name` and the value it holds, or nothing when the owner is not a path |

## Behavior

A capitalized name that holds nothing in the scope of the region is not a binding of the region. The region
reads it as the module or type a path starts with. [[Eval Loop Tier]] drops such a name from the bindings it
reads, so the region does not refuse on a name that carries no value.

`qualifiedName` looks up the owner first. When the owner holds a value, the access is that value's member, and
the function returns nothing. When the owner is a name a built-in type shares, the first argument decides the
call, and the function also returns nothing. Otherwise it looks up the path and returns it with its value.

[[Eval Vm Tagged Emit]] uses the result in two places. A member read of a scalar constant becomes a constant of
the plan, recorded as a `Held` entry under the path. A call through a path inside an inlined body is lowered in
place through [[Eval Vm Tagged Call]], under the path as its name, so the body runs in the region.

## Invariants

- A path is looked up only when the owner holds no value and is not a built-in type's name. A value's member and
  a built-in type's method are never read as a path.
- A constant read through a path is recorded with its path, so a later entry that finds a different value under
  the same path makes a new plan. See [[Eval Vm Tagged Call]].

## Failures and negative logic

An owner that is itself a value, or that a built-in type shares, is left to the evaluator, as before. A path that
holds a value that is not a scalar constant keeps the region out. A path that holds nothing keeps the region out,
and the evaluator answers.

## Dependencies and consumers

Requires [[Eval Env]], [[Eval Value]], and the declared-owner rule. Consumed by [[Eval Vm Tagged Emit]] and
[[Eval Loop Tier]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1358.

- **Q:** Why not decide by spelling alone? **A:** A constant such as `TABLE` is capitalized too, so what the name
  holds decides. A capitalized name that holds a value is that value or its member, and only a name that holds
  nothing is read as a module or a type a path starts with.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Loop Tier]] · [[src/Pudu/Eval/_MOC]]
