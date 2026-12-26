---
type: module
path: "@root/src/Pudu/Diagnostic.hs"
fidelity: Active
domain: "[[Diagnostic]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.57
depth_status: MEDIUM
coupling: 2.0
interface_stability: 1.0
tags: [module, medium]
aliases: [Diagnostic Model]
---

# Diagnostic Model

> `{-| @Diagnostic.Compiler.Module — stabilizes actionable compiler failures -}`

## Purpose

Represent phase-independent structured [[Diagnostic]] values with stable codes, spans, help, related locations, and deterministic ordering. Rendering is intentionally outside the first model slice.

## Interface

### Signatures

```haskell
data DiagnosticCode -- constructor hidden; Eq, Ord, and Show

data Severity = Error | Warning | Note
  deriving stock (Eq, Ord, Show, Enum, Bounded)

data Related = Related
  { relatedSpan :: !Span
  , relatedMessage :: !Text
  }
  deriving stock (Eq, Show)

data Diagnostic -- constructor hidden; Eq and Show

mkDiagnosticCode :: Text -> Maybe DiagnosticCode
diagnosticCodeText :: DiagnosticCode -> Text
diagnostic :: DiagnosticCode -> Severity -> Span -> Text -> Maybe Diagnostic
diagnosticCode :: Diagnostic -> DiagnosticCode
diagnosticSeverity :: Diagnostic -> Severity
diagnosticSpan :: Diagnostic -> Span
diagnosticMessage :: Diagnostic -> Text
diagnosticHelp :: Diagnostic -> Maybe Text
diagnosticRelated :: Diagnostic -> [Related]
withHelp :: Text -> Diagnostic -> Diagnostic
withRelated :: Related -> Diagnostic -> Diagnostic
data Call = Call { callName :: Text, callSite :: Maybe Span }
withCall :: Call -> Diagnostic -> Diagnostic
diagnosticCalls :: Diagnostic -> ([Call], Int, [Call])
sortDiagnostics :: [Diagnostic] -> [Diagnostic]
hasErrors :: [Diagnostic] -> Bool
```

### Governance

- Codes are opaque and validate the exact five-character `E/W`, phase `0..7`, three-ASCII-digit groups in [[architecture/SEMANTICS#Diagnostic Contract]]. Error/code-family mismatch is rejected; `Note` may retain either family.
- `withRelated` preserves insertion order for explanatory causality.
- The call trace is a bounded record of the calls a failure passed through. `diagnosticCalls` returns the innermost calls, the count of calls left out, and the outermost calls. The trace keeps 24 innermost and 8 outermost calls, so a runaway recursion reports in constant space. Argument values are never recorded. See [[Diagnostic Calls]].
- Deterministic ordering is source display name, start, end, severity rank (`Error`, `Warning`, `Note`), code, message, help, then ordered related display locations/messages.
- An exact repeat of an earlier diagnostic is given once. `sortDiagnostics` groups equal neighbours after sorting, so a check that reaches one place twice reports it once.
- The ordering canonically orders render-distinct diagnostics. Structurally unequal diagnostics from separate opaque snapshots with identical render keys may retain producer order because no deterministic snapshot key exists and their rendered output is identical.
- Messages are non-empty developer-facing text. An empty internal message is replaced deterministically with the diagnostic code so renderers never receive an empty primary message.
- The `Diagnostic` constructor and writable record fields are hidden so callers cannot bypass message normalization; explicit accessors are read-only.

### Linkage

- **Requires:** [[Source]], [[Diagnostic]], [[grammar/haskell]].
- **Consumed by:** every later compiler phase.

## Generated diagnostic provenance

Construction of a diagnostic on a generated span adds its derive definition and
request as related authored spans. This shared boundary preserves context across
checker, resolver, evaluator and backend producers. Ordinary diagnostics are
unchanged. Explicit field-bound diagnostics keep the field primary and add the
request themselves.

- **Q:** Decorate every producer separately? **A:** No, attach origin notes at the
  central constructor. _Rationale:_ no phase can silently lose generated context.
  _Rejected:_ inconsistent per-producer origin formatting.

## Algorithm

1. Validate a code's exact ASCII family/group shape, then construct a base diagnostic only when severity and code family agree, normalizing an empty message to a stable code-based fallback.
2. Decorators add help or append related locations without changing code/severity/span.
3. Sort by the complete render key so parallel or recovery paths cannot reorder distinct output nondeterministically; never order by ephemeral snapshot allocation identity.
4. Detect blocking errors by severity only, never code prefixes or rendered text.

## Negative Logic (Prohibited Paths)

- No raw host exceptions or process stderr as messages without translation.
- No severity inferred from a code string.
- No empty, malformed, unknown-group, or severity-incompatible diagnostic code.
- No deduplication by message text.
- No public construction or record update that bypasses primary-message normalization.
- No rendering/color/terminal width in the model.

## Edge Cases

- Multiple diagnostics may share a span/code when distinct related context exists; phase owners suppress cascades.
- Related locations may be in other sources.
- Empty related list and absent help are ordinary.
- Empty input message becomes `compiler diagnostic <code>`; this is an internal-defect fallback, not a user-facing phase template.
- Invalid code shape or error/warning family mismatch prevents diagnostic construction.
- Same-name/same-offset diagnostics from separate snapshots compare unequal but have the same render key; their relative structural order is intentionally unspecified and output-equivalent.

## Depth

DEPTH 0.57 (MEDIUM). The interface centralizes a durable cross-phase product contract but rendering and registry validation will deepen it later. Deletion would scatter ordering and error-gate policy across phases.

## Grill Log

- **Q:** Store diagnostic messages as variants or text? **A:** Store stable code plus rendered-neutral text initially; later registries can centralize templates. _Rationale:_ exact phase contexts vary while codes carry compatibility. _Rejected:_ untyped text only; enormous closed diagnostic sum before feature set exists.
- **Q:** Deduplicate diagnostics centrally? **A:** Only exact repeats, in `sortDiagnostics`. _Rationale:_ two values equal in every field are one finding reached twice, and a repeat needs no causal judgement. _Rejected:_ span or message set deduplication that hides legitimate findings, since two findings at one span with different text stay apart. Resolved 2026-12-25.
- **Q:** Is warning an error under warnings-as-errors? **A:** That is CLI policy, not model severity mutation. _Rationale:_ preserve semantic classification. _Rejected:_ rewriting warning values.
- **Q:** May callers construct or update diagnostic records directly? **A:** No; the type is opaque and exposes read-only accessors plus invariant-preserving decorators. _Rationale:_ otherwise an empty primary message could bypass normalization. _Rejected:_ exporting `Diagnostic(..)` or writable record labels.
- **Q:** Is a stable partial render key deterministic enough? **A:** No; after location, severity, and code, compare every remaining rendered field. _Rationale:_ stable sort alone preserves nondeterministic producer order for render-distinct diagnostics. _Rejected:_ relying on input order when output differs.
- **Q:** Can opaque snapshot identity complete the key? **A:** No; process-local allocation order is not reproducible. _Rationale:_ snapshot-distinct values with the same complete render key produce identical output, so only their unobservable relative identity order remains unspecified. _Rejected:_ sorting by `Unique`; source-content traversal or collision-prone hashes.
- **Q:** Keep repeated list append for related locations? **A:** No; use an internal sequence for amortized O(1) decoration and expose an ordered list view. _Rationale:_ callers should not become quadratic when causal context grows. _Rejected:_ repeated `list <> [item]`; exposing the internal container.

## Variants

- A diagnostic registry module will later validate code uniqueness and provide canonical templates.

Resolved Grill Log (#1277): `withSpan` replaces only the primary span, and the message, code and related locations are kept. _Rationale:_ moving a report must not change what it says. _Rejected:_ rebuilding the report at a new place.

## Referenced by

[[src/Pudu/_MOC]] · [[Source]] · [[Diagnostic]]
