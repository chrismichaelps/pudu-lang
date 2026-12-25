---
type: module
path: "@root/src/Pudu/Eval/Compile/Site.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile Site]
---

# Eval Compile Site

## Purpose and interface

What the syntax of a call site settles, so a run does not settle it again at every call. A call site is a callee and its arguments as written. Most of what the call needs follows from that syntax, and the rest is the first call's answer, kept for the site.

- `siteEntry` answers the direct entry for a site. It is the first call's `directEntry`, found when a run asks, and kept in a reference the site owns.
- `directCallee` answers whether a callee found in module scope is what the call machinery would reach, so the direct path may be taken.
- `lendsExclusively` answers whether an argument is written `&mut`, which lends a place and keeps the general path.
- `callParts` lists the syntax the call machinery reads through its compiled parts: the callee's parts and each argument's parts.

## Algorithm and invariants

The direct branch of [[Eval Compile]] applies to a call whose callee is a path whose first name is not a slot of the body being compiled, with no argument written `&mut`, and whose resolved module function has no exclusive parameter and passes `directCallee`. Its arguments are compiled once. At run time:

- `siteEntry` first asks `entersDirectly`. A run that drops values or counts work gets no entry and does not settle the site, so its answer is never kept.
- The first call that may enter finds the entry with `directEntry`, which needs the run's compiled-body cache. The answer is kept in the site's reference, including a negative answer. A closure's entry does not change between calls, so a kept negative answer stays correct.
- A kept entry is entered as it is. Where a site has no entry, its careful path checks at each call whether a local now has the first name; if one does, the general call runs, and otherwise the closure is invoked directly with the evaluated arguments.
- The kept entry is entered with the compiled arguments, through [[Eval Call Enter]].

`directCallee` admits a plain name at once. For member syntax it admits a path whose owner is its declared owner, or a closure that is a MultiMap transparent wrapper. Any other member syntax keeps method dispatch.

`callParts` takes the callee through `calleeParts`, which is the receiver of a member callee and never the member itself, and the inner callee of a type application. Each argument contributes itself and, when it is written `&` or `&mut`, its operand.

## Dependencies and consumers

Requires [[Eval Call]] for `directEntry`, [[Eval Call Enter]] for `Entry` and `entersDirectly`, [[Eval MultiMap]] for the transparent wrapper check, [[Eval Call Path]] for the qualified parts, and [[Eval Declared Owner]] for the owner check. The compiled call site that uses the entry, and `enterWith`, are in [[Eval Compile]]. Consumed by [[Eval Compile]], which holds the site's reference and its compiled arguments.

## Negative logic

- No entry for a closure that is async, takes an exclusive parameter, has no captured environment, or has no layout: [[Eval Call Enter]] answers `Nothing` for those, and that answer is kept.
- No settling of a site in a run that drops values or counts work.
- No site entry for a closure that calls itself, and no direct call past a local of the same first name.
- No compiled member callee: a member callee is dispatched from its receiver.

## Grill Log

- **Resolved 2026-12-25, refs #1369**
- **Q:** Why find the entry at the first call and not when the site is compiled? **A:** The entry needs the run's compiled-body cache, and that exists only while the program runs. Compilation does not run in that environment.
- **Q:** Why keep a negative answer? **A:** An answer that the closure cannot be entered directly is the same at every call. Keeping it spares each call the lookup. _Rejected:_ asking again on each call, which costs the same answer each time.
- **Q:** Why does the run's drop or count state decide whether a site is settled? **A:** Entry skips the bookkeeping a drop or a counted step needs. A site settled in such a run would skip that bookkeeping for every later call in the same run.
- **Q:** Why does `directCallee` admit member syntax only for a declared owner? **A:** Method dispatch on a receiver may select an implementation the path does not name. A path whose owner is its own declared owner names one implementation, so the direct call reaches what dispatch would reach.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Compile]] · [[Eval Compile Walker]] · [[Eval Call Enter]] · [[Eval Call]]
