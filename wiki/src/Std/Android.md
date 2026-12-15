---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Android.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, android, interop]
aliases: [Std Android]
---

# Std Android

## Purpose and interface

Calls into the Java side of an Android application through the platform's JNI bridge: the
application activity, classes by binary name, instance and static methods, constructors,
fields, object arrays and string conversion.

- `type Java = { handle: Int64 }`: a held Java object. A zero handle is Java null.
- `type Argument`: one call argument tagged by its JNI kind (`Flag`, `Byte`, `Character`,
  `Short`, `Whole`, `Long`, `Single`, `Real`, `Object`, `Text`).
- `type Thread = Background | Main`; `type Call = { target, method, signature, arguments, thread }`.
- `activity()`, `classNamed(name)`, `invoke`, `invokeStatic`, `invokeReal`, `invokeStaticReal`,
  `invokeObject`, `invokeStaticObject`, `construct`, `text`, `string`, `field`, `staticField`,
  `length`, `element`, `same`, `isNull`, `release`, `encode`.

## Grill Log

- **Q:** Why is the argument list encoded into a tagged byte buffer rather than passed one by one?
  **A:** The foreign bridge takes one flat buffer of arguments. Each entry is a one-byte JNI letter
  followed by its little-endian bits, and text carries a 32-bit length before its bytes, so the
  native side reads every argument without knowing the call's signature.
- **Q:** Why is a `Single` rounded at the call rather than stored as a float?
  **A:** A `Single` is carried as a Float64 and the native side rounds it once to the platform float,
  so the program never holds a second rounding.

## Referenced by

[[Standard Library]]
