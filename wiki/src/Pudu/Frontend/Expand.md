---
type: module
path: "@root/src/Pudu/Frontend/Expand.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.78
depth_status: DEEP
coupling: 3.0
interface_stability: 0.8
tags: [module, deep]
aliases: [Macro Expansion]
---

# Macro Expansion

## Purpose

Replace every macro call with the macro's body, substituting arguments and renaming the bindings the body introduces, before name resolution runs.

## Interface

### Signatures

```haskell
expandModule :: Module -> (Module, [Diagnostic])
```

## Governance

- Expansion runs before name resolution, matching [[architecture/SEMANTICS]]'s ordering. The phases that follow never see a macro call, so none of them needs a rule for one.
- A parameter's declared kind is checked against the argument at the call: an expression parameter accepts anything, an identifier parameter accepts a bare name, a block parameter accepts a block. The diagnostic names the argument and the parameter, which is the point of typed parameters — a token-tree matcher can only describe its own state.
- Arity is exact. A macro takes what it declared, and a mismatch reports both counts.
- Every binding the body introduces is renamed at each expansion with a name no source text can spell. Block declarations extend the rename environment only for the following statements and result in that block; nested scopes do not leak their renames. This is the hygiene rule [[grammar/pudu]] states, enforced rather than trusted: a `let` inside a body can neither capture an argument nor leak to the caller.
- A name the body merely mentions is left alone, and resolves where the macro was expanded. Definition-site resolution for free names needs expansion and resolution to share a representation and is recorded as open in [[Macro Design]].
- Arguments are expanded before they are substituted, so a macro receives fully expanded syntax and nesting terminates from the inside out.
- Expansion is bounded. A macro that expands into itself exhausts the depth budget and reports at the call that started it, rather than looping.
- Expanded syntax carries the call's span. A diagnostic inside an expansion therefore points at what the reader wrote, not at a position in a body they may not have read.
- A call that cannot expand becomes an explicit invalid node, so later phases do not explain the same defect a second time.
- Every position an expression may stand in is reached through [[Syntax Rewrite]], the value of a `break` included.
- When the complete walk encounters no macro call and reports no finding,
  return the original module tree. An explicit change witness records every
  call before expansion or rejection; hygiene identity allocation does not
  decide tree sharing. The walk still detects unknown calls.
- Lambda parameter defaults and bodies use the same expansion walk as named
  functions, including callbacks inside derive members. Type parameters,
  annotations and `where` clauses remain intact for later phases.
- Substituted lambda body keys retain generated definition/invocation identity
  through [[Macro Substitution]], so nested closures do not alias compiled code.
- Expansion walks an `IfLetExpression` subject, then block, and else branch while retaining its
  pattern and surface constructor. Pattern binding semantics remain owned by resolution and typing.
- An `if let` pattern's bindings are macro-introduced names. Hygiene renames both each binding and
  its uses in the success block; record shorthand keeps the field selector and becomes an explicit
  nested binding when its local name must change. The subject and else branch exclude those local
  renames because the successful bindings are not in scope there.
- A derive declaration's member bodies expand like an impl's, and a compile-time loop expands its
  source list and body while keeping the element binding, its type, and the bounds exactly as
  written. The loop's element is renamed inside the body alone: the source is substituted before
  the binding exists, matching the `if let` rule, while the element type and bounds declare types
  rather than binding values and are never renamed.
- A `SetExpression` is traversed member by member in source order in both expansion and hygienic
  substitution. Its constructor and member order are retained.

- **A macro argument of the wrong kind is `E1054`, not a code beside `E1048`.** `E1049` already belongs to the statement-separator rule [[grammar/pudu]] states, and one code cannot mean two things — a reader looking it up would be told about a macro argument or about a missing line break depending on which answer they found first.

### Linkage

- **Requires:** [[Syntax Tree]], [[Syntax Rewrite]], [[Diagnostic Model]], [[Source]], [[Macro Design]], [[src/Pudu/Frontend/Expand/Substitute]].
- **Consumed by:** [[Compiler Pipeline]], between parsing and [[Name Resolution]], and [[Compiler Program]] for the authored analysis documentation projection.

## Algorithm

Collect the module's macros, then walk every declaration and expression. At a call, check arity and kinds, bind parameters to arguments, substitute while extending a lexical rename environment at each introduced binding, retag with the call's span, and expand the result again at one greater depth.

## Negative Logic (Prohibited Paths)

- No name resolution, no typing, no evaluation, no access to the filesystem or host, no repetition or pattern matching over token trees, no expansion of item or statement positions, and no silent acceptance of a call it could not expand.

## Edge Cases

- A macro whose body contains another macro call expands the inner call after substitution, so a parameter may carry a call the outer body then places.
- A recursive macro reports once, at the outermost call, because the depth check fires before any further substitution.
- A module with no macros walks unchanged and reports nothing.

## Depth

DEPTH 0.78 (DEEP). One entry point hides collection, kind checking, hygiene renaming, substitution, span retagging, and depth bounding.

## Grill Log

- **Q:** Keep a reconstructed tree when expansion changed nothing? **A:** Share
  the original after the complete walk records no macro calls and no findings.
  _Rationale:_ expansion allocates about 27 MB on the branch-heavy input and can
  retain a second tree. _Rejected:_ skipping the walk when no macro is declared,
  which would suppress E1047 for an unknown call; structural equality rescans;
  coupling syntax changes to the hygiene counter.
- **Q:** Can a lambda be an opaque leaf? **A:** No; walk its defaults and body
  through the function traversal. _Rationale:_ derive callbacks may contain
  valid or unknown macro calls, and both must reach expansion before resolution.
  _Rejected:_ returning the original lambda without inspecting its children.
- **Q:** Where does expansion belong in the pipeline? **A:** Between parsing and resolution. _Rationale:_ [[architecture/SEMANTICS]] says so, and it means no later phase carries a case for a construct that should already be gone. _Rejected:_ expanding during resolution, which would make the resolver's two passes see different trees.
- **Q:** How is hygiene enforced? **A:** By renaming each introduced binding at expansion and carrying that rename only through its lexical scope. _Rationale:_ a precomputed body-wide map cannot distinguish a successful pattern branch from its else branch or following expressions; a scope-local environment preserves the language's binding rules mechanically. _Rejected:_ a body-wide rename map; syntax contexts threaded through untyped token trees; trusting authors to pick unlikely names.
- **Q:** What span does expanded syntax carry? **A:** The call's. _Rationale:_ a reader debugging a diagnostic can see the call; they may never have opened the macro. _Rejected:_ the definition's span, which points into code the reader did not write; synthetic spans, which point nowhere.
- **Q:** Should an unexpandable call be left in the tree? **A:** No; it becomes an invalid node. _Rationale:_ leaving it would make every later phase carry a case for it and risk a second diagnostic for one mistake. _Rejected:_ leaving the call; aborting the compile.
- **Q:** May `if let` preserve its pattern unchanged through macro substitution? **A:** Not when the pattern binds a name. _Rationale:_ renaming only the success-block use disconnects it from the binder, while renaming neither permits capture at the call site. _Rejected:_ treating pattern bindings as ordinary mentions.
- **Q:** May duplicate Set members be collapsed while expanding? **A:** No. _Rationale:_ two equal
  results may contain different macro calls or effects; uniqueness belongs to the evaluated Set,
  not to syntax. _Rejected:_ syntax-level deduplication.
- **Q:** Why decompose Expand into coordinator and Substitute submodule? **A:** Following AGENTS.md guidelines (<500 lines), extracting pure AST expression/pattern substitution and hygienic variable renaming into `Pudu.Frontend.Expand.Substitute` cleanly isolates AST manipulation from expansion depth tracking and macro verification.

## Variants

- Item and statement macros, repetition, and definition-site resolution for free names each extend this module; [[Macro Design]] records what each one still needs decided.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Macro Expansion Spec]] · [[Macro Design]] · [[Compiler Pipeline]] · [[Name Resolution]] · [[Syntax Tree]]
