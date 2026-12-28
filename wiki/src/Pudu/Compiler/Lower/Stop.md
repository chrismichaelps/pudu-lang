---
type: module
path: "@root/src/Pudu/Compiler/Lower/Stop.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Stop]
---
# Compiler Lower Stop

Export lowerPanic and lowerUntypedConvert for direct calls, and panicBody and
untypedConvertBody for the value bodies [[Compiler Lower Intrinsic]]
registers. Direct calls run every argument first; an argument that stops
stops the call. Then CoreFailText ends the program at the call: E7007 with
the argument as message for panic, E7012 with the fixed message and help for
convertInteger. Value bodies use CoreFailCaller with the same codes.

## Resolved Grill Log

The message and help text are the interpreter's, copied once here. Direct
and value forms share these definitions. The result is Never; no Option is
constructed for an untyped conversion. See [[Native Stopping Builtins]].

## Grill Log

- **Q:** Does `panic` add help text to its diagnostic?
  **A:** No. `panic(message)` reports E7007 with the message as written and no help, so the program's own text is the whole report.
- **Q:** When does an untyped `convertInteger` refuse?
  **A:** Only after its value has run. The value is evaluated first, then E7012 is reported at the call, so a side effect in the value still happens.

## Referenced by

[[Compiler Lower Body]] · [[Compiler Lower Intrinsic]] · [[src/Pudu/Compiler/_MOC]]

## Arguments that are not one Str (#633)

Checking types panic as `fn(Str) -> Never` (#634), so `panic(5)` and `panic()` are
reported before lowering. Lowering keeps the refusal for the same shape: it runs the arguments, then refuses E7007 "panic" with help
"panic takes one string argument", directly or through a value
(wrongPanicBody), as the interpreter does.

Wording comes from Pudu.Diagnostic.Evaluation. (#633)

## Panic through runtime layouts (#956)

Resolved Grill Log: direct and stored panic both read the runtime
alternative before choosing the message. Keep the source call as
the diagnostic location in both forms.
