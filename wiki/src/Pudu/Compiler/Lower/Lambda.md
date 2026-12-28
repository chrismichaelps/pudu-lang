---
type: module
path: "@root/src/Pudu/Compiler/Lower/Lambda.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Lambda]
---
# Compiler Lower Lambda

Resolved Grill Log. A retained constructor specializes through
[[Compiler Lower Sum]], has no captures, and retains its variant identity.

Resolved Grill Log. Indirect calls specialize when a retained native
argument cannot project to the checked slot, including concrete
layouts. Select the stored body by identity and retain its captures.

## Purpose and interface

Function values under [[Native Closures]].

- `lowerLambda` lifts a lambda into a function of its own whose first
  parameter is its closure, and answers a `CoreClosure` over it.
- `lowerFunctionValue` answers a closure naming the actual module function
  without a forwarding frame; its ABI has no environment parameter (#568).
- `lowerValueCall` calls through any value of function type.
- `lowerLambdaWithInputs`, `lowerFunctionValueWithInputs`, `lowerTask`,
  `specializeCallable` and `specializeTraversalCallback` are exported beside them.

## Lambdas

A lambda captures the enclosing locals among the names it mentions
(`reachableNames`, the evaluator's own over-approximation), copied when the
lambda is evaluated. A name one of the lambda's own parameters carries is that
parameter's: the parameter shadows the enclosing binding of the same name, so
the enclosing copy is not captured and the body reads the parameter it was
given. The lifted body declares each capture as a local read from
its closure, so the body reads the copy and never the enclosing variable. Its
key is the key of the body it was written in plus its offset, so a lambda
inside a specialized body is lowered once per copy. A key seen before keeps its
first lowering. The parameters and result come from the lambda's checked
function type. A lambda returning print's Result refuses, and so does an async
lambda.

Resolved Grill Log: a parameter that shadows an enclosing binding of the same
name is the parameter, and the enclosing binding is not captured. _Rationale:_ a
parameter is nearer than any enclosing name, so a capture of the same name
would shadow the parameter in the lifted body and the lambda would read the
enclosing copy — answering with the wrong value, and refusing outright when the
two names have different types. _Rejected:_ capturing the enclosing name and
letting the capture win, which answers a different program than the one
written.

## Calls through values

A callee runs before supplied arguments. The frame retains each value in
evaluation order, including a callable selected from a field. Supplied
arguments use the checked closure input types for dynamic widening before
the call is emitted, including calls with a hidden default argument count.

## Resolved Grill Log

- **Q:** Who owns an async function's parameters natively? **A:** Its task. The
  outer call only makes the task, and an async lambda's body ends when the task
  is made, so dropping there would run before the body. _Rationale:_ the task
  is the only place that runs after the body. Rejected: dropping at the outer
  function's end.

- **Q:** Copy or reference captures? **A:** Copy, as the evaluator's snapshot
  does; reassigning a captured `var` later changes nothing the lambda sees.
  Assigning a captured name inside the lambda is rejected by checking (E3076).
- **Q:** How does a named function become a value? **A:** A box names its
  actual target and owns no captures. It renders as `<fn name>` and retains
  its source identity; dispatch does not add a forwarding call (#568).
- Function values compare equal when written in the same place (the lambda's
  span, or the named function), as `Eq Closure` leaves captures out.

## Dependencies and consumers

[[Compiler Lower State]] · [[Compiler Lower Types]] · [[Compiler Lower Generic]] ·
[[Compiler Lower Control]] · [[Core IR]]

Resolved Grill Log (#828): value calls lower the target first, including
function-valued members. The frame retains that target before reading any
argument. A Never target emits no argument effects.

## Expansion mark on lifted sites

`siteOf` appends `expansionMark` to the span text that keys a lifted closure. A closure written in generated code therefore has a site that differs from the site of each other copy of the same written position.

## Grill Log

- **Q:** Why does a closure's own parameter stop a capture of the same name?
  **A:** The parameter shadows the enclosing binding. Capturing the enclosing copy would place it beside the parameter, and the body would read the copy rather than the argument.
- **Q:** Who drops the parameters of an async lambda?
  **A:** Its task. A synchronous lambda drops owned parameters when its body ends, but an async body ends as soon as its task is made, so the task owns them until it finishes.
- **Q:** Why do named function values keep the target's own parameter ABI?
  **A:** A value that names a module function is that function, so its ABI and call depth are the target's; no forwarding frame is added.
- **Q:** Why does a lifted closure's site carry the expansion mark? **A:** A derive or macro repeats one written position once per field or use, and each copy holds its own constants and types, so the copies must not share one site.

## Referenced by

[[Compiler Lower Body]] · [[Native Closures]]

## Named callable dispatch (#568)

Resolved Grill Log: Replace named forwarders with closures naming their actual admitted target. Enqueue the target and register empty captures/name/site with closureHasEnvironment false. Lambdas keep the lifted function and set the flag true.

## First-class output builtins (#569)

Resolved Grill Log: Set closureIsBuiltin false for named source targets and lifted lambdas; hidden-environment behavior remains explicit.

## Defaults through values (#638)

A value call whose checked callee type requires fewer parameters than it has
passes suppliedArguments. Resolved Grill Log: the formed type already ends
with the count, so the closure and frame arity agree.

Closure info passes closureMethod = Nothing. (#644)

## Mutable loans (#794)

A call through a value whose checked function type has `&mut` inputs goes
to [[Compiler Lower Loan]] with the callee as `Through`. A lambda with
`&mut` parameters lowers its body with those parameters loaned, returns
typed at its declared result, and closes its trailing result over the
finals.

## Owned closure parameters (#1028)

A closure's parameters are adopted before its body is lowered, so a
parameter that owns a value needing drop is dropped when the closure's scope
ends. The body closes the scope it opened; the scope left is the closure's
own, holding its parameters, so it closes with the body.

Resolved Grill Log: a closure's parameters are ordinary owned binders of the
closure, as a named function's are of the function. The closure owns the
value it was handed and drops it when the closure ends; the caller's move
facts decide whether the closure holds the only reference.

## Tasks and async lambdas (#846)

An async body lifts as a task: a function of nothing over the names it
mentions, registered beside the body it was written in and shown under the
task's name. An async lambda's body is the task it answers. Making a task
inside an `async with scope` offers it to the innermost scope and the scope's
joiner, which runs it and stashes a failure for the scope's function. Resolved
Grill Log: one lifted function serves a written lambda and its async form; a
task lends no `&mut` parameters and runs only when awaited or joined.

`lowerTask` and `liftFunction` take the set of handed parameter ids, the
parameters of an async function that its task owns. A captured handed local is
adopted by the lifted body through `adoptOwned`, and a handed parameter is
captured even when the body never names it. An async lambda does not adopt its
own parameters: its body ends as soon as the task is made, so the task takes
them instead.

## Calls through runtime callable alternatives (#956)

Resolved Grill Log: match the saved callable before making its ordinary
typed call. Each reachable arm uses the declared input carriers and the
actual closure result carrier. Join heterogeneous results after the call.
A noncallable value retains the normal runtime call diagnostic.

## Array callback signatures (#956)

Resolved Grill Log: a written callback uses the array's native input
carriers when they differ from checking's. Each lifted body receives the
carriers used by its call site, and its key includes those inputs.
Named callbacks use the same exact copies as direct calls. Both explicit
returns and the tail contribute native result carriers before frame emission.

## Stored callable dispatch (#956)

Resolved Grill Log: Select a stored callable by native body identity and build a typed copy using the held capture values. Hold the callee and arguments once and keep their evaluation order.

## Runtime layouts in stored methods and builtins (#956)

Resolved Grill Log: A selected method copy reads the original receiver capture. A selected intrinsic copy has no environment and keeps the intrinsic call-depth rule.

Resolved Grill Log: a selected open traversal derives its instantiated fact
and result carrier from the supplied callback or seed when building a copy.
The copy keeps the captured receiver and original method identity.
The collection entry can select any bound builtin traversal template.
A concrete template uses the supplied callable layout and records the
result discovered by lowering its body. Other callbacks retain the
ordinary mismatch diagnostic.

## Native task result layouts (#956)

Resolved Grill Log: A task retains its captures and settles its actual result. Its joiner stashes a selected failure in the exact carrier used by the scope.

## Native mutable loan layouts (#956)

Resolved Grill Log: A named or lifted loaned callable advertises the actual result tuple. An indirect call selects its body while retaining the original closure environment.

## Stored mutable parameter layouts (#956)

Resolved Grill Log: Keep the requested input vector in the lifted body template. Rebuilding the original callable must reproduce its body key when its mutable parameters have widened.

## Selected indirect call arity

Resolved Grill Log: [[Compiler Lower Default]] selects arity using
the retained callable. Projection and specialization use the written
slots after selection. Unreachable operands do not run after an
earlier control transfer.

## Mutable finals through ordinary checked calls

Resolved Grill Log: inspect the retained callable's physical
signature for a possible final tuple, including alternatives.
Pass the already evaluated callee into [[Compiler Lower Loan]]
before lowering arguments. A matching tuple is only a reason to
preserve places. The selected callable profile still decides which
positions, if any, return finals.

Resolved Grill Log: collection callback specialization prefers bound builtin traversals and otherwise adapts any matching stored callable to the held item layout, as indirect calls do.
## Owned indirect-call arguments (#1028)

Capture temporary owners while evaluating arguments to a stored callable. Retain them through callable and arity selection and argument projection. Only a selected, compatible invocation transfers the owners to the callable; the failing branch retains them for caller cleanup.

Resolved Grill Log: dispatch still evaluates the callee before arguments and does not consume arguments on a noncallable or arity failure.
