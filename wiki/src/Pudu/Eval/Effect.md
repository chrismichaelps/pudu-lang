---
type: module
path: "@root/src/Pudu/Eval/Effect.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.85
tags: [module, medium, runtime]
aliases: [Eval Effect]
---

# Eval Effect

`channelPullWithin` is an effect, dispatching mathematical token and wait values to [[Eval Concurrent]].
It encodes timeout as `None`, closure as `Some(None)` and delivery as `Some(Some(value))` inside
`Result`. Resolved Grill Log: preserve nested option shape and E7009 constant-evaluation refusal.

Disposal primitives dispatch one token to [[Eval Concurrent]] and return Result[(), Str]. They belong
to the ordinary effect list and remain forbidden during constant evaluation. Resolved Grill Log:
resource cleanup follows the same admission boundary as resource creation.

## Purpose

Perform the operations that reach outside the program — reading and writing files, the environment,
the clock, subprocesses, the terminal — and refuse them where reaching outside is not allowed.

## Interface

```haskell
effectBuiltins :: [Builtin]
callEffect     :: Span -> Builtin -> [Value] -> Evaluator Value
```

### Governance

- **Every effect answers with `Result[T, Str]` rather than failing.** The language has no
  exceptions, so a missing file is an outcome a caller handles rather than a control transfer it
  cannot see. The failure carries what the operating system said, which is more useful to a
  program's own user than a message this compiler invented.
- **Effects are refused while a constant is folded**, reported as `E7009`. A `const` initialiser
  runs inside the compiler, so reading a file there would make the compiled output depend on the
  machine that compiled it. The refusal names the same reason whichever effect was reached for, so
  a reader learns the rule rather than one instance of it.
- `effectBuiltins` is one list. The evaluator and the checker both read it, so they cannot disagree
  about which names exist, and adding an effect is one edit rather than three.
- Nothing here decides *whether* a function may perform an effect — only whether the current context
  admits one. [[ADR-0009]] proposes moving that decision into the type, where a signature could
  state it; today it is a runtime gate because effects have no static vocabulary.

### Linkage

- **Requires:** [[Eval Value]], [[Eval Env]], [[Eval Io]], [[Eval Clock]], [[Diagnostic Model]].
- **Consumed by:** [[Eval Builtin]].

## Algorithm

Check that the context admits effects, dispatch on the built-in tag, perform the operation through
[[Eval Io]] or [[Eval Clock]], and wrap the outcome as `Ok` or `Err`.

## Negative Logic (Prohibited Paths)

- Synchronous failures become a Result or diagnostic; interruption remains a control signal.
- No effect performed during constant folding, on any path.
- No typing decisions.
- Network connect/send/receive effects carry a millisecond operation timeout; negative retains the
  unbounded low-level primitive and non-negative expiry returns the stable host failure text that
  `Std.Net` and `Std.Tls` classify as their operation-timeout variants.
- Desktop open/present/pump/configure/close effects delegate to an evaluation-local [[Eval Desktop]] store.
  They accept only explicit tokens and byte payloads, and remain forbidden during constant folding.
- Bounded device playback delegates to [[Eval Audio Device]]. The effect receives an admitted PCM
  format, exact bytes, queue bounds, and a finite deadline; it returns the acknowledged frame count
  and owns no persistent evaluator token.
- Persistent audio effects delegate to the evaluation-local [[Eval Audio Stream]] store. They keep
  native identity out of values, preserve Pudu token values exactly until lookup, bound writes
  and draining close, and project negotiated format plus telemetry as scalar arrays.

## Seek and await effects

`SeekReaderBuiltin` calls `seekHandleAt` and yields unit. `TlsAwaitBuiltin` calls `awaitTls` on the current TLS store with the connection token and yields a Bool. Both builtins are in the effect list.

## Grill Log

- **Q:** Change the arity of the existing network effects? **A:** No. _Rationale:_ compiler-provided
  prelude functions are public source contracts even when standard-library wrappers are their main
  caller. _Rejected:_ silently turning every two-argument network call into a type error.
- **Q:** Leave a timed-out stream token usable? **A:** No. _Rationale:_ a partial write or interrupted
  TLS record leaves the next operation unable to know its position. _Rejected:_ retrying on an
  indeterminate stream.
- **Q:** Implement a one-off host demo outside the effect boundary? **A:** No. _Rationale:_ desktop
  resources need the same typed failure and constant-folding refusal as other device effects.
  _Rejected:_ a CLI-only window shortcut.
- **Q:** Let audio playback bypass effect refusal because its input is already bytes? **A:** No.
  _Rationale:_ device access is observable even when its samples are pure. _Rejected:_ dispatching
  it with the pure byte primitives.
- **Q:** How does an await reach its connection? **A:** Through the current TLS store, using the connection token passed as the first argument.

## TLS and binary compression implementation contract

Dispatches tlsUpgradeWithin through socket/TLS ownership transfer. gzipCompress and gzipDecompress invoke bounded host codec adapters; these host effects are unavailable during constant evaluation.

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.

## Atomic byte replacement (#385)

`WriteFileAtomicallyBuiltin` belongs to `effectBuiltins` and dispatches
`[StrValue path, BytesValue contents]` to [[Eval Io]]'s `writeBytesAtomically`,
wrapping the outcome as `Result[(), Str]`. The ordinary effect-admission and
confinement checks run before dispatch.

Resolved Grill Log: atomic replacement is an explicit filesystem effect, so neither
constant folding nor confined evaluation can bypass the filesystem boundary.

`ClockNanosBuiltin` answers `monotonicNanoseconds` as an Int (#670); it joins the listed effects,
so compile-time evaluation refuses it with E7009 like `clock`.

## WebView and file effects (#833)

Dispatches `webviewSend`, `webviewPump`, `webviewEvents`, `webviewBody` and `webviewRespond` to
[[Eval Webview]], and `modifiedTime` and `executablePath` to [[Eval Io]]; each answers a `Result`.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Builtin]] · [[Evaluator]] · [[ADR-0009]]

## Bounded mutex effect (#476)

mutexAcquireWithin dispatches two mathematical integers to [[Eval Concurrent]] and wraps its boolean result. Constant evaluation refuses it with E7009. The effect list installs it automatically; [[Eval Confinement]] admits evaluation-owned synchronization.
Resolved Grill Log: retain the existing arity and packed tags. This closed dispatch table has a bounded size exception at 748 lines; only registration and one delegation change here, with lifecycle policy kept in the coordinator. A dispatch extraction requires its own cohesive phase contract. Synchronous failures are projected; interruption remains a control signal.

## Joined scope retirement (#480)

mutexClose dispatches one mathematical token through the ordinary effect boundary and wraps Result[(), Str]. Constant evaluation refuses E7009; interruption remains a control signal. Resolved Grill Log: this closed delegation table has a bounded exception at 751 lines; only registration and delegation enter it, with closure policy owned by the coordinator.
