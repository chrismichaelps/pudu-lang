---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Held.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: SHALLOW
coupling: 3.0
interface_stability: 0.8
tags: [module, shallow]
aliases: [Repl Held]
---

# Repl Held

## Purpose

Name the last result `it`, so that a reader can continue from a value without retyping its expression.

## Interface

### Signatures

```haskell
data Held = Held { heldText :: !Text, heldProduced :: !Produced }
heldName :: Text
heldFrom :: Text -> EntryResult -> Maybe Held
mentionsHeld :: Text -> IO Bool
heldSession :: Held -> Session -> Session
nameHeld :: EvaluationContext -> (Session -> IO ()) -> Session -> Held -> IO EntryResult
```

### Governance

- An expression result is kept beside the session, not in it. The session is what later entries are compiled against; a kept value that entered the session would be replayed with every later entry.
- `it` is bound lazily. When a later entry names `it`, the statement `let it = <the expression>` is added to the session and `it` is bound to the kept value. The expression does not run again.
- A kept value is used only when the added statement type-checks in the present session and its type equals the type the value was produced at. The check is what refuses a value after one of its names has been declared again.
- A unit result and a refused entry keep nothing.
- An entry that is the name `it` alone keeps what was there: the kept value is left in place.

### Linkage

- **Requires:** [[Repl Session]], [[Eval Value]].
- **Consumed by:** [[Repl Context]], [[Repl Dispatch]], [[Pudu REPL]].

## Algorithm

After an accepted expression entry, build a `Held` from its text, its checked type and its value. When an entry mentions `it`, type-check `heldStatement` in the present session, compare the resulting type with the type the value was produced at, and bind the value only when they match. Otherwise refuse the entry with the diagnostic from the check.

## Negative Logic (Prohibited Paths)

- No re-evaluation of the expression to recover a value.
- No statement is added to the session for an expression that nothing names.
- No `it` is bound from a value whose type was not confirmed in the present session.

## Edge Cases

- A result of type unit keeps nothing, so `it` after a declaration refers to the earlier value, or reports that nothing is held.
- A refused entry leaves the kept value in place.

## Depth

DEPTH 0.45 (SHALLOW). A record, a check, and a statement builder; the session does the compiling.

## Grill Log

- **Q:** Why not add the `let` statement after every expression? **A:** The session buffer would grow with every entry, and each later entry would re-run values the reader did not ask for. _Rationale:_ binding on use keeps the buffer as long as the reader's own statements. _Rejected:_ adding the statement after every expression, which moves values the reader still wants to use and makes every entry slower.
- **Q:** How is the kept value known to match its type? **A:** The added statement is checked in the present session, and its type is compared with the type the value was produced at. _Rationale:_ a name declared again after the value was produced changes the type, and the comparison catches that before the value is bound. _Rejected:_ trusting the kept value; comparing the text of the names only.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
