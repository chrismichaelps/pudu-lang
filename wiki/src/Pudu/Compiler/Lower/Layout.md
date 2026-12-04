---
type: module
path: "@root/src/Pudu/Compiler/Lower/Layout.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Layout]
---
# Compiler Lower Layout

## Purpose and interface

Export `moduleLayouts`: the layout of every record and sum a lowered module
mentions, closed over the layouts they reach, for `coreModuleLayouts`.

## Grill Log

- **Q:** Why carry layouts beside the functions instead of inside the types?
  **A:** Types name records and sums by identity only, so a recursive sum stays
  a finite type; the layout map is where each is spelled out once.

## Closure layouts (#555)

Resolved Grill Log: every function type met gets a `CoreClosureLayout` of the
lifted functions whose closure has that type, empty when none was made.

## Arrays (#556)

Resolved Grill Log: an array type's element and the new Core shapes are
collected.

## Sequence patterns (#558)

A sequence pattern contributes its items' locals and its bound rest's.
`CoreFailText`'s computed help is walked like its message.

## Integer conversion (#560)

The conversion shapes contribute their operand's locals.

## Maps and sets (#561)

A map contributes its key, its value and the `(key, value)` tuple its entries
use; a set its member.

## Char from a code (#562)

`CoreCharOfCode` contributes its operand's locals.

## Range values (#564)

Range shapes contribute their operands' locals.

## Bytes (#565)

Byte operations contribute their operands' locals.

## Resolved Grill Log for #876 — Native callback lowering

Reach record layouts through callback signatures even when the handler or
foreign function is the only user. The callback context has no value layout.

## Referenced by

[[Compiler Lower]] · [[Core IR]] · [[src/_MOC]]

## Output Results (#566)

Resolved Grill Log: CoreOutputError contributes its operand types and locals during layout collection, including the surrounding Result layout. See [[Native Output Results]].

## Named callable dispatch (#568)

Resolved Grill Log: Form named callable layout keys from all actual parameters and result; lifted lambda keys still use their first environment parameter. Handle zero-parameter named functions.

## First-class output builtins (#569)

Resolved Grill Log: Collect CoreRuntimeKind operands exactly as the prior variant-name operation; callable layouts include generated intrinsic bodies by actual parameter/result ABI.

## Indexed stores (#840)

A store closes over its held type. Resolved Grill Log: the key is always Int and needs no layout.

## Foreign calls (#853)

Resolved Grill Log: visit foreign call operands just as ordinary call
operands. A folded record literal used only as a foreign argument still
needs its nominal layout for frame lowering and C packing.

## Resolved Grill Log for native callback groups

Keep callback registration, handler record and trampoline types available for emission.

## Resolved Grill Log for Objective-C delegates

A delegate construction contributes the value types of every method's group member signature, so the layouts those methods cross are emitted even when no foreign function names that member.

## Owned releases (#1028)

A release statement contributes the released local's own type. The local holds
the value whose carrier is released, so its layout must be among the layouts
the frame emits.

Resolved Grill Log: the release's type is the local's type, not the type of
the carrier the release names. _Rejected:_ dropping the release from the
layout walk, which would leave a released aggregate without a layout.

## Stored callable dispatch (#956)

Resolved Grill Log: The closure-target test contributes the type and nested layouts of its closure operand.

Resolved Grill Log: pattern projections contribute their destination
slot types and every layout used by the copied expressions.
