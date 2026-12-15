---
type: module
path: "@root/src/Pudu/Compiler/Lower/Default.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Default]
---
# Compiler Lower Default

Export takesSuppliedCount, suppliedArguments and lowerDefaultedBody. A function
with defaults has one extra trailing Int parameter, the count of arguments
the call supplied. lowerDefaultedBody lowers each default in the callee,
after the parameters before it are in scope, and puts
`if supplied <= i { parameter = default }` in front of the body for each
defaulted parameter i, in order. suppliedArguments builds a call's argument
list: what it wrote, a CoreAbsent zero per omitted parameter, then the count.

Only the trailing run of defaulted parameters can be omitted. Defaults
ahead of a required parameter occupy supplied positions. The hidden count
follows the written slots and does not appear in C export parameters.
The checked signature determines whether the count exists.

## Resolved Grill Log

The expression and body lowerers come in as arguments so Call can use the
helpers without importing Body. A default widens to its parameter type through the ordinary dynamic
conversion. A remaining type mismatch refuses with E6001; a Never default stops the prologue like any block. See
[[Native Default Parameters]].

## Grill Log

- **Q:** How does a function with defaults know how many arguments were supplied?
  **A:** Every such function takes one extra parameter, the supplied count. The body opens by giving each parameter the call did not reach its default, in order, so a default may read the parameters before it.
- **Q:** Where is a default expression lowered?
  **A:** In the callee, after the preceding parameters are in scope. A default cannot see the caller's locals.
- **Q:** Why does the hidden count share an ordinary integer slot?
  **A:** The slot is reused by every callable. The identity of the selected closure decides whether the slot belongs to the caller, so no separate calling convention is needed.

## Referenced by

[[Compiler Lower]] · [[Compiler Lower Call]] · [[Compiler Lower Lambda]] · [[src/Pudu/Compiler/_MOC]]

## Runtime supplied count

Resolved Grill Log: the callee checks an actual missing required
parameter in declaration order. Earlier omitted defaults execute
before that check, and the failure points at the caller.

## Selected method argument counts

Resolved Grill Log: check for surplus values using the selected
signature's written slots. With no defaults, an omitted slot names
the first missing parameter. With defaults, pass the actual count
so that the callee runs its defaults and diagnoses missing parameters
in order. Report an invalid count only after supplied operands run.

[[Compiler Lower Method]]

## Stored callable argument profiles

Named, lifted and bound callable templates identify their written
parameters and whether their body accepts a supplied count.

Resolved Grill Log: retain the evaluated callee and arguments before
branching on callable identity. A fixed-arity function ending in Int
can share its layout with a defaulted function. Use the layout to
request discovery and the callable identity to choose the count.

[[Compiler Lower Array Loop]] · [[Compiler Lower Lambda]]

Resolved Grill Log: the same invocation profile can name exclusive
parameter positions. Loan preparation retains places before selection,
while each selected invocation uses only its own final positions.
[[Compiler Lower Loan]]

Resolved Grill Log: use the possible shape of an exclusive
return tuple to schedule profile selection. The shape does not
distinguish an ordinary tuple from a tuple carrying mutable finals.

Resolved Grill Log: retain the builtin family and method name beside the
selected callable's written count. A count mismatch evaluates every
supplied operand before reporting the builtin's invocation diagnostic.
