---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Aggregate.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Aggregate]
---

# Eval Vm Tagged Aggregate

## Purpose and interface

Layer 3 planning of records, arrays, maps, and options. It emits construction, element access, and
in-place mutation for each aggregate kind. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]],
and [[Eval Vm Tagged Pack]].

## Records

`Name{field: e, ...}` emits each field into consecutive registers in declaration order, taken from the
program's declared record fields, then emits MAKE_RECORD. Member reads address those registers directly.

A field assignment changes a record in place, and the record is then tracked as an array is: two names that share it
are planned against that sharing. A record-kinded name may be assigned a record of the joined kind.

## Tuples

`emitTuple` lowers a non-empty tuple literal. Its items are evaluated left to right, and each item's register
is held across the items after it, as call arguments are. Every item must be a nested kind, so a map item is refused. The items are then
copied into consecutive registers and built with MAKE_RECORD into a `KindTuple` of their kinds. Member reads
`t.0` and index reads `t[0]` address those registers directly; the index must be a literal.

Tuples are never changed in place, so a tuple register may be shared by two names and by the slots of an
array.

## Arrays

`a = a.push(e)` and `a = a.set(...)` mutate the array in place. An array can start empty: its element
kind is `KindPending` until the first push fixes it. Element kinds are any classified kind.

The element of a push or set must pass `storedAs`, which admits any nested kind and borrows the register it stores.
A copied kind is stored by value. Text, bytes, tuples, records and arrays are stored as their shared register.
A map is not storable, because a lookup may index it in place.

## Array literals

`emitArray` lowers `[]` and an array literal with at least one computed item. It starts from an empty array of its own
and pushes each item in order, so the array holds storage that nothing else shares and may be changed in place later.
A literal whose items are all constants keeps the constant path.

## Maps

| Operation | Opcode |
|---|---|
| `m.get(k)` | MAP_GET (returns `Some` or `None`) |
| `m = m.insert(k, v)` | MAP_INSERT (in place) |
| `m.contains(k)` | MAP_CONTAINS |
| `m = m.remove(k)` | MAP_REMOVE (in place) |
| `m.size()` | MAP_SIZE |

Keys are a whole number, a character or text (`isKeyKind`). Values are of any kind that may stand inside another
(`isNested`), so a map may hold text, arrays, records, tuples, sums and options. An empty map starts with `KindPending`
key and value kinds. The first operation indexes the packed entries into an open-addressing table in the arena
(splitmix64 mix, linear probing, backward-shift deletion, growth at 70 percent load). See [[pudu-vm-map]].

## Options

`Some(e)` emits MAKE_VARIANT with tag 1. `None` is a constant of kind `KindOption KindPending`, and its
payload kind is fixed by the first `Some` that joins with it. Both are built by [[Eval Vm Tagged Variant]].

Index receivers and method receivers go through `holdAcross` ([[Eval Vm Tagged State]]).

## Aliasing

A `let` of an aggregate copies it into a register of its own and marks both names borrowed, unless the value is
a freshly built record, tuple or array, which keeps its register. An array is fresh when it is `[]` or a literal with a computed item. Without a copy, the VM's push, set, and insert would write
through to every register that shares the storage. The declaration case of [[Eval Vm Tagged Emit]] enforces the rule.

A write to a borrowed but unpinned array (element set, push, pop, or the set helper)
first emits `ARRAY_COPY` ([[Eval Vm Tagged Isa]], code 69), which gives the array storage of its own, or `ARRAY_OWN` (code 90)
when the register has a guard (#1415, see Guarded copies below). The write then
stays in the VM. The register stays borrowed, because a branch not taken leaves it shared. A pinned register still
declines; see [[Eval Vm Tagged State]].

## Writes that assign

A write in place reads its index, and whether its storage is shared, before its value is evaluated. A value that
assigns a name may change either, so a write whose index, key or value assigns is left to the evaluator. The check is
`settled`, which tests each expression with `expressionAssigns` from [[Eval Vm Tagged Reason]]. It applies to array
element and push writes, index writes, record field writes, and map inserts and removes.

A value written into a map is held twice first, so a write through the value's own name is planned against that sharing.

## Invariants

- An aggregate is mutated only through `a = a.op(...)` or `m = m.op(...)` on the same name.
- No two names share an array or map register that is written. A borrowed array is copied before its first write.
- A record is changed only by a write to one of its fields, reached from its own name.
- Tuples are immutable once built. An array stores a nested value only by sharing its register.
- A write in place whose index, key or value assigns a name is never planned by this module. `settled` decides it.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Pack]], and
[[Eval Vm Tagged Reason]]. Consumed by [[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Path]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why mutate arrays and maps in place? **A:** The planner accepts only `a = a.push(e)`,
  `a = a.set(...)`, and `m = m.insert(k, v)` on the same name, and refuses aggregate aliases. No other name
  can observe the old value, so in-place update is equivalent to the persistent update.
- **Q:** Why may records share a register while arrays and maps may not? **A:** A record is never mutated
  after construction, so sharing cannot be observed. Arrays and maps are mutated, so they must not be shared.

Resolved 2026-12-15, refs #1212.

- **Q:** Why may tuples be stored in an array while records may not? **A:** A tuple is never changed after it is
  built, so an array and the name it came from can share one tuple register and neither can observe a change.
  A record can be changed in place by a field assignment, which would reach an array holding the same register.
  Refusing records keeps the array's element fixed; the planner falls back to the evaluator for them.

Resolved 2026-12-15, refs #1216.

- **Q:** Why copy a borrowed array on write instead of declining to the evaluator? **A:** A decline sends the whole
  loop to the evaluator for one shared name. `ARRAY_COPY` gives the register its own items, so the write reaches no
  other register. The register stays borrowed, because a branch not taken leaves it shared.
- **Q:** Why does a pinned register still decline? **A:** Another name or a constant reads a pinned register
  directly, so its storage cannot be replaced by a copy. See [[Eval Vm Tagged State]].

Resolved 2026-12-25.

- **Q:** Why may an array now hold a record and a tuple, when it was refused a record before? **A:** A stored value is marked as held twice at the store, so a field write through its own name is planned against that sharing and does not reach the array unseen. A map stays out, because a lookup may index it in place.

Resolved 2026-12-25.

- **Q:** Why leave a write to the evaluator when its value assigns, rather than read the value first? **A:** The index and
  whether the storage is shared are read before the value. A value that assigns may change either, so the write would act
  on what was read before that change. A loop could then write the wrong element, or write through an array another name
  held. Leaving the write to the evaluator keeps its answer, at the cost of speed on that one statement.

## Tuple parts and array items (#1408, #1409)

A tuple's `first` and `second` are read as tuple elements at their positions. `at`, `first` and `last` on an array read the item through a bounds test, and answer `Some` of the item or `None` through `someWhen` in [[Eval Vm Tagged Variant]] (#1408).

## Float functions (#1418)

A method called on a number whose name is a numeric method is passed to `emitNumericMethod` in [[Eval Vm Tagged Numeric]], with the receiver's kind. A method of another kind keeps the existing path.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Path]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-map]] · [[Eval Vm Tagged Numeric]]

## Pop on owned arrays (#1212)

`xs = xs.pop()` on an owned array lowers to `ARRAY_POP` ([[Eval Vm Tagged Isa]], code 67). The opcode drops
the last item. An empty array stays empty, which matches the evaluator's pop on an empty array, returning it
unchanged. A pop that does not have this exact assignment shape is not lowered and falls back.

## Carried sums (#1351)

- A carried sum is a single scalar slot, so it adds no aggregate form. Sums that do not meet the carried rule are left to the evaluator.
- Option construction moved to [[Eval Vm Tagged Variant]], which builds and tests both `Option` and declared sums.

## Bytes at an index (#1354)

`bytes.at(i)` with an integer index lowers to BYTES_AT (70, [[Eval Vm Tagged Isa]]). The result kind is
`KindOption (KindInt (UnsignedKind 8))`, so `if let Some(b) = data.at(i)` and comparisons with `None` or with a
`Some` of a byte use the existing option paths. The receiver is a bytes register and nothing is allocated. An index
of any other kind is not lowered and falls back.

## Str.length() (#1360)

`Str.length()` lowers to STR_SCALARS (73), which counts the characters of the text through the arena's count cache. A loop that tests an index against `text.length()` counts the text once. See [[pudu_vm_text]] and [[Eval Vm Tagged Text]].

## Variant parts

- A record kind is made by `recordKind`, which refuses a record whose field holds the same record type. Such a record stays on the evaluator.
- A field assignment is accepted only when the assigned kind is nested and does not mention the record's own type.
- `Result` is a built-in sum whose `Ok` and `Err` parts are pending until a value shows their kinds.

## Nested reads and writes

Arrays and records may stand inside one another, so a read of a field or element of a name in the layout may
take storage that the name's own slot points at. Two modes make the read:

| Mode | Read | Used when |
|---|---|---|
| `Kept` | `KEEP_FIELD` or `KEEP_ITEM` for a kind that shares storage, otherwise a plain read | the result is held in a register |
| `Passing` | `VIEW_FIELD` or `VIEW_ITEM` for a kind that shares storage | the next read or method consumes the value at once |

`emitPassing` gives a read of a nested place the `Passing` mode when its root is a name in the layout. A method
`length` or `isEmpty` with no arguments, and an index read whose index is settled, are read this way. Every other
read is `Kept`. `readInner` chooses between the two, and `keptField` and `keptItem` in [[Eval Vm Tagged State]]
choose the plain or the kept opcode for a kind.

A field write to a record another name shares is no longer declined. `emitFieldAssign` gives the record its own
storage first, through `owning`, as an element write does, and it is declined only when the record is pinned.

`ARRAY_COPY` also copies a record. Copying clears the marks of the items in both copies, since the storage behind
each item is then reached from two slots.

`owning`, `settled` and `storedAs` are exported so that [[Eval Vm Tagged Path]] can plan writes into nested places
with the same rules as the one-step writes here.

### Invariants of nested reads

- A passed read is not held twice, and the next read or method uses its result before any other read of the slot.
- A kept read clears the mark on the slot, so a later write through the slot's own name copies first.
- A record is written in place only after `owning` has given it storage of its own.

## Resolved Grill Log (nested reads)

Resolved 2026-12-25.

- **Q:** Why separate a passed read from a kept one? **A:** A passed read ends at once, so the slot may keep its mark and
  no storage is shared. A kept read gives the value to a register that outlives the read, so the slot's mark is cleared
  and a later write copies first.
- **Q:** Why copy a shared record on a field write instead of declining? **A:** A decline sends the loop to the evaluator
  for one shared name. The copy costs one pass over the record, and the write then reaches no other name.

## Character code (#1413)

`code()` on a receiver of kind `KindChar` answers the register of the receiver, with the platform signed integer kind.
No instruction is emitted, because a character's slot holds its code point. See [[Eval Vm Tagged Character]].

## Character code (#1413)

`code()` on a receiver of kind `KindChar` answers the register of the receiver, with the platform signed integer kind.
No instruction is emitted, because a character's slot holds its code point. The lowering matches the method name
`code` and no arguments. See [[Eval Vm Tagged Character]] for the reverse direction.

## Guarded copies (#1415)

- A write to a borrowed, unpinned array or record whose register has a guard in `tGuards` emits ARRAY_OWN (90) with the guard
  as its second operand, in place of ARRAY_COPY. ARRAY_OWN copies only while the guard is zero, and sets it to one after the
  copy. [[Eval Vm Tagged Isa]] describes the instruction.
- A write to a borrowed register without a guard emits ARRAY_COPY as before, and `owning` records the register in `tCopied` so
  that [[Eval Vm Tagged State]] can give it a guard when the loop is lowered again.
- A write outside a loop has no guard, so it copies at each write, as before.

Resolved 2026-12-26, refs #1415.

- **Q:** Why does a write in a loop copy once and not at each write? **A:** The copy is needed only when the storage is shared
  since the last copy. The guard in [[Eval Vm Tagged State]] carries that fact from one write to the next. Rejected: a copy at
  every write.
- **Q:** Why is a write outside a loop not guarded? **A:** A guard is made only when a loop is lowered again, so a write with
  no loop around it has nothing to carry a guard across.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Isa]] · [[src/Pudu/Eval/_MOC]]

## Named element reads (#1416)

A read of an element or field that is not passed through to a name keeps its kind for the compiled code. `readInner`
emits the read through `tNaming` with the kind of the element, so the instruction says whether the value is one scalar
word or a float. A read that shares storage with its source is not named, since the storage is passed on whole. See
[[Eval Vm Tagged Isa]] and [[pudu_vm_isa]].

Resolved 2026-12-26, refs #1416.

- **Q:** Why name only the reads that are not passed on? **A:** A passed read shares the source's storage, so the value
  is the whole slot and no single word stands for it.

## Array writer lowered in place (#1421)

`emitArrayAssign` recognises a writer whose body is `xs.remove(i).insert(i, v)` as an index assignment. Before #1421 the lowering did not record the name it read, so a loop that ran this writer and later ran a different writer reused the first plan. The lowering now calls `emitIndexAssign` with `relying` over the body's span from [[Eval Vm Tagged Call]], which records the writer's name and span.

Resolved 2026-12-26, refs #1421: an in-place writer is a named read of the caller's scope like any other inlined call, so it is recorded the same way.
