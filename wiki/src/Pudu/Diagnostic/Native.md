---
type: module
path: "@root/src/Pudu/Diagnostic/Native.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Diagnostic Contracts]
---
# Native Diagnostic Contracts

Export nativeRefusal, toolchainNotFound, toolchainWrongTarget,
toolchainInvocationFailed, toolchainTimedOut, toolchainRejected and
toolchainPublishFailed. They own E6001 through E6006, and toolchainWrongTarget
shares E6002 with toolchainNotFound. They return ordinary Diagnostic errors with
the caller's source span. No native command or process execution is added.

E6001 names the unsupported construct; E6002 names the compiler search, or a
chosen compiler that does not build for the target; E6003 preserves the start
failure; E6004 reports the wait bound in seconds; E6005 preserves the
caller-supplied captured output; E6006 preserves the publication failure.
E6001/E6002/E6004/E6005 carry actionable help. None adds related spans. This
projects the existing completion branch's wording.

## Resolved Grill Log

- Code literals are closed and validated by the diagnostic registry gate.
- Keep source snapshot/span identity; never fabricate an environment source.
- Process discovery, capture limits, timeout and atomic publication belong to
  later toolchain integration, not these value constructors.
- Preserve caller detail, Unicode and internal newlines. No host IO occurs here.
- This independent review partition keeps #486 and native execution delivery open.

## Referenced by

[[src/_MOC]] · [[Native Diagnostic Contracts Delivery]] · [[Diagnostic Model]]
domain: "[[Diagnostic]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, diagnostics, backend]
aliases: [Diagnostic Native, Native Diagnostics]
---

# Diagnostic Native

## Purpose and interface

The single module that owns every diagnostic the native compilation path can
raise, so the `E6xxx` family has one home and the code registry sees each code
exactly once. Refusals about the program (`E6001`) and failures of the native
toolchain (`E6002`–`E6006`) are built here as ordinary [[Diagnostic Model]]
values with the construct's span; the caller renders them exactly like any
other diagnostic.

```haskell
nativeRefusal :: Span -> Text -> Diagnostic            -- E6001
toolchainNotFound :: Span -> Text -> Diagnostic        -- E6002
toolchainWrongTarget :: Span -> Text -> Text -> Text -> Diagnostic -- E6002
toolchainInvocationFailed :: Span -> Text -> Diagnostic -- E6003
toolchainTimedOut :: Span -> Int -> Diagnostic         -- E6004
toolchainRejected :: Span -> Text -> Diagnostic        -- E6005
toolchainPublishFailed :: Span -> Text -> Diagnostic   -- E6006
```

Message contracts:

- `E6001` — `the native backend does not support <construct> yet`, help gives `pudu run`
  and points to the reported construct as the place to adapt the source.
- `E6002` — the C compiler could not be found, naming what was searched
  (`PUDU_CC` or `cc`) and how to point at one. For a chosen compiler
  (`toolchainWrongTarget`), the message names the compiler and the triple it does
  not build for, followed by the probe's output; help names the triple and
  offers unsetting `PUDU_CC`.
- `E6003` — the compiler could not be started, with the operating system's
  reason.
- `E6004` — the compiler did not finish within the bounded wait, naming the
  seconds.
- `E6005` — the compiler rejected the generated C, with its captured output
  bounded and marked when truncated.
- `E6006` — the compiled artifact could not be published to the output
  path, with the operating system's reason.

## Governance

- All six codes are errors; none has related notes; only `E6001` and `E6002`
  carry help.
- Spans point at the program being built: a refusal at the refused construct,
  a toolchain failure at the root module's first token. The interpreter's
  renderer then shows a real file and line, never a fabricated location.
- Messages state what happened and what to do; they never suggest installing
  software or retrying blindly.

## Negative Logic (Prohibited Paths)

- No diagnostic from this module is a warning, and none is suppressed by lint
  policy.
- No toolchain failure is rendered as a compiler crash: the compiler's own
  output is quoted as captured, bounded, and attributed to the toolchain.
- No second module may raise an `E6xxx` code; that is what keeps the family's
  meaning in one place.

## Dependencies and consumers

Requires [[Diagnostic Model]] and [[Source]] spans. Consumed by [[Compiler
Lower]] and the `pudu build --native` path in [[Pudu CLI]]. [[Backend
Runtime]] prints byte-compatible text for `E7004`/`E7005`, but those codes
belong to [[Diagnostic Arithmetic]], not here.

## Grill Log

- **Q:** Why does the toolchain failure carry the root module's span instead
  of no span? **A:** A `Diagnostic` without a location cannot be rendered with
  an excerpt and would name a file no reader has; pointing at line 1 of the
  program being built is the one honest location, and the message carries the
  environment detail. _Rejected:_ spanless diagnostics and synthetic file
  names.
- **Q:** Why one module for six codes when the registry only forbids sharing?
  **A:** The family is the unit a reader looks up; one module makes "what can
  native compilation tell me" a single page and a single mirror, and it keeps
  message wording reviewable in one diff. _Rejected:_ codes split across
  lowering, the emitter, and the CLI.
- **Q:** Why is the compiler's output in `E6005` bounded before construction?
  **A:** A `Diagnostic` is a value that may be logged, cached, or rendered
  many times; bounding at construction is the only point where the bound
  cannot be bypassed. _Rejected:_ truncation at render time.

## Referenced by

[[src/Pudu/_MOC]] · [[src/Pudu/_MOC]] · [[Compiler Lower]] ·
[[Backend Toolchain]] · [[Pudu CLI]] · [[Backend]]

## Mobile target diagnostics (#878)

`platformSdkMissing :: Span -> Text -> Text -> Diagnostic` owns `E6007`:
`the <target> target needs its platform SDK, which was not found: <detail>`,
with help naming Xcode with `PUDU_XCRUN` and the Android NDK with
`ANDROID_NDK_HOME`. `targetRefusal :: Span -> Text -> Text -> Text ->
Diagnostic` owns `E6008`: `the <target> target cannot carry <construct>:
<reason>`, with help to build for the host or keep the construct out of the
program. Both are errors at the root module's span ([[Native Mobile Targets]]).
Resolved Grill Log: a refusal decided from runtime parts has no construct span,
so the message names the construct; codes stay literal in this one module,
which the registry gate checks.

## Platform ledger diagnostics (#926)

The mobile family now runs E6007 through W6017. Each is an error or a warning of the
same [[Diagnostic Model]] shape, built in this module from a [[Backend Ledger]] finding
or a missing SDK, at the root module's span.

| Code | Severity | Message | Help |
| --- | --- | --- | --- |
| E6007 | error | the `<target>` target needs its platform SDK, which was not found: `<detail>` | names Xcode with `PUDU_XCRUN` and the Android NDK with `ANDROID_NDK_HOME` |
| E6008 | error | the `<target>` target cannot carry `<construct>`: `<reason>` | build for the host or keep the construct out of the program |
| E6009 | error | the installed Xcode `<found>` is below the ledger minimum `<minimum>` | names the minimum and `PUDU_XCRUN` |
| E6010 | error | the store rule `<store>` takes effect with Xcode `<xcode>` and SDK `<sdk>`; the selected SDK `<found>` does not meet it | device builds only; names the rule's Xcode, SDK and source |
| W6011 | warning | the installed Xcode `<found>` is newer than the tested `<tested>`; the build proceeds | asks for the suite to run and the version to be recorded |
| E6013 | error | the application's assets cannot be packaged: `<reason>` | names the file and the rule it breaks: a name other platforms may read differently, or a symbolic link |
| E6014 | error | the program requests the permission `<key>`, which the manifest's `[app.permissions]` does not declare | names the key to declare with its reason |
| E6015 | error | the manifest's `[app.permissions]` names `<key>`, which no permission kind has | names the manifest line; the keys are those of [[Std Mobile Permission]] |
| E6016 | error | the permission `<key>` is declared with an empty reason | names the manifest line; the reason is the text the person reads |
| W6017 | warning | the permission `<key>` is declared but the program never requests it | the build proceeds; remove the declaration or the request that was meant |
| E6018 | error | pudu.toml line `<line>`, [app] `<key>`: `<reason>` | names the key; the reason says what a store or platform would refuse |
| W6012 | warning | the store rule `<store>` is not met by the installed toolchain, and either takes effect within `<days>` days or is already in effect for a development (simulator) build | names the rule's Xcode, SDK and source |

- A refusing `StoreRuleMissed` for a Distribution build is E6010. The same finding for a
  Development build is a W6012 warning, since only device builds are submitted.
- `StoreRuleDue` is W6012 with the day count.
- `XcodeBelowMinimum` is E6009 and always refuses.
- `identityRefused` is E6018, one per `[app]` value that cannot be built. It refuses the build, names the manifest line and key, and normalizes nothing.
- Warnings render as one line `warning[W60nn]: message` with the build output, not as
  diagnostics that stop the build.

Resolved Grill Log: E6007 and E6008 are listed here so the family has one table; their
definitions are unchanged. One code per distinct meaning: a warning and a refusal never share
a code, and a development rule miss uses W6012 rather than a new code. _Rejected:_ a separate
code for each platform rule, which would multiply the family without a different fix.
