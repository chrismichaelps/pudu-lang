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
- `mentionsHeld` answers whether an entry reads `it`. `it` counts as read only where a name is read: not
  after `let` or `var`, not before `:`, not after `.`, and not inside a plain string. A `{it}` hole in a
  template string is read, because the hole is an expression.
- When the last result can no longer be named, an entry that means something without it goes on, and the
  session is the one the entry was checked in. Any other entry that reads `it` is refused, and the reason
  is reported: the last result cannot be named, because its expression no longer means what it did.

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
- **Q:** Why does `it` count as read only where a name is read? **A:** The word `it` also appears where it
  declares a name (`let it = 3`, `var it`), labels a field or parameter (`P{it: 1}`, `fn f(it: Int)`), or
  is the member of something (`p.it`). None of those reads the last result. _Rationale:_ an entry that
  declares `it` for its own use must not be refused for a result it never reads. _Rejected:_ counting every
  whole-word `it`, which refused declarations and labels that do not read the result. (refs #1296)
- **Q:** When the last result can no longer be named, should an entry that does not need it still be
  refused? **A:** No. An entry that means something without `it` goes on in the present session; any other
  entry is refused with the reason. _Rationale:_ refusing `let it = 3` because an earlier result changed type
  blocks an entry that never reads it. _Rejected:_ refusing every entry while the last result cannot be
  named, and silently dropping `it` from entries that read it. (refs #1296)

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
