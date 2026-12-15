---
type: module
path: "@root/src/Pudu/Compiler/Lower/Store.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Store]
---
# Compiler Lower Store

Export lowerStorePrimitive and storeCallable. `lowerStorePrimitive` answers
direct calls of `bucketsOf`, `hashOf`, `mixHash`, `multiMapAdd` and
`multiMapContains`;
`storeCallable` gives the same bodies over a callable's parameters for a
solved signature. Store methods themselves are in [[Compiler Lower Keyed]].

`bucketsOf()` requires a solved `CoreStoreType` result and no arguments.
`mixHash` requires one Int operand and an Int result. `hashOf` takes any
native value and answers Int: text, bytes and integers hash by their own
bytes, anything else by the text `show` gives it; a `Result[(), Str]` print
value refuses. The MultiMap pair is
delegated to [[Compiler Lower Multi Map]].

## Resolved Grill Log

Lower operands once in source order, stopping on Never before later ones.
Admit only exact checked signatures; anything else refuses at the call or
reference. Direct calls and callable bodies share one builder per primitive,
so they cannot drift. No inference and no fallback to another collection.

## Grill Log

- **Q:** How is a key hashed?
  **A:** Text, bytes and integers hash by their own bytes. Any other value hashes by the text it shows, so one rule covers every key kind.
- **Q:** What does an empty store look like?
  **A:** It is the store built from no pairs, the same value `storeOf` would build from an empty array.
- **Q:** What happens when an operand never returns?
  **A:** The call ends before later operands run, as with other direct builtin calls.

## Referenced by

[[Compiler Lower Body]] · [[Compiler Lower Intrinsic]] · [[Native Indexed Stores]]
