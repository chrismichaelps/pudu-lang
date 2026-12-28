---
type: module
path: "@root/src/Pudu/Source.hs"
fidelity: Active
domain: "[[Source Text]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.61
depth_status: MEDIUM
coupling: 1.0
interface_stability: 1.0
tags: [module, medium]
aliases: [Source]
---

# Source

> `{-| @Source.Text.Module — preserves stable source locations -}`

## Purpose

Represent immutable [[Source Text]] identity and half-open spans while centralizing offset validation and user-facing line/column lookup.

`authoredSpan` drops a span's generated identity, keeping its authored offsets.

## Interface

### Signatures

```haskell
newtype SourceName = SourceName { unSourceName :: Text }
  deriving stock (Eq, Ord, Show)

newtype Offset = Offset { unOffset :: Int }
  deriving stock (Eq, Ord, Show)

data Source -- constructor hidden; content-bounded O(name length) Show, no Eq
data Span   -- constructor hidden; O(1) Eq and content-bounded O(name length) Show

data Position = Position
  { positionLine :: !Int
  , positionColumn :: !Int
  }
  deriving stock (Eq, Ord, Show)

newSource :: SourceName -> Text -> IO Source
sourceName :: Source -> SourceName
sourceText :: Source -> Text
sourceLength :: Source -> Offset
unOffset :: Offset -> Int
emptySpan :: Source -> Span
zeroOffset :: Offset
offsetFromInt :: Int -> Maybe Offset
advanceOffset :: Int -> Offset -> Maybe Offset
mkSpan :: Source -> Offset -> Offset -> Maybe Span
zeroWidthSpan :: Source -> Offset -> Maybe Span
mergeSpans :: Span -> Span -> Maybe Span
enclosingSpan :: Span -> Maybe Span
spanSource :: Span -> SourceName
spanStart :: Span -> Offset
spanEnd :: Span -> Offset
offsetPosition :: Source -> Offset -> Maybe Position
```

### Governance

- Offsets are zero-based Unicode scalar indices in the decoded `Text` representation for v0.1, not raw UTF-8 bytes; the distinction is recorded here to avoid false byte-offset claims.
- Spans are half-open `[start,end)` and retain an opaque `Unique` minted once at source ingestion. Equal display names or content do not make separately ingested snapshots mergeable.
- Lines/columns are one-based for user display.
- Constructors validate ordering and source bounds; raw record constructors are not exported.
- `newSource` computes scalar length once. Span checks and `sourceLength` use the cached strict field, so token emission cannot rescan the full source for every span.
- Public accessors are total. Accessors, cached length, span equality, and `mergeSpans` are O(1); content-free `Show` is O(source-name length); `offsetPosition` is O(log line count).
- `newSource` is the only identity-minting effect. All span construction, traversal, merging, and later compiler phases remain pure.

- **A position is found, not counted to.** Where each line begins is built once, in the pass that already reads the text, and `offsetPosition` looks the answer up. Folding over the first *n* characters cost what it skipped, and every caller asks per token rather than once — laying out a file asked for every token it held, which made formatting cost the square of the file's size and checking it nearly as much.
- **The line table is built one line at a time.** The scan jumps from one line break to the next,
  so it costs a step per line; folding a record over every character allocated twice per character
  of every file read, on every run. A carriage return, a lone newline, and each half of a CRLF pair
  begin column one exactly as before.
- **A source's content digest is formed at most once, and only when asked.** A cache of compiled
  products keys by it; nothing else pays for it.
- **`sameSource` compares ingestion identity**, which two readings of one file with the same name and
  contents do not share; the lexer uses it to refuse a mark taken on another snapshot.
- The line starts are read straight off the rule a count would follow, so the answers agree with what counting gave: a carriage return begins a line, a newline after one continues it rather than beginning another, and a newline alone begins one. A carriage-return-newline pair records twice, once after each half, because a position between them is column one as surely as the position after them is.

- **The walk that builds the index accumulates into a strict record, not a tuple.** `foldl'` forces what it accumulates only to weak head normal form, and a tuple already is one, so the offset and the running position would each build a chain of unevaluated work as long as the text — paid for at the end, and held in memory the whole way. Formatting sixteen thousand lines went from 12.42s to 0.38s on that alone.

### Linkage

- **Requires:** [[Source Text]], [[grammar/haskell]].
- **Consumed by:** [[Diagnostic Model]], [[Token]], and later compiler phases.

## Generated provenance contract

`generatedSpan :: Int -> Span -> Span -> Span` retains the definition span's real
bounded offsets and records its definition span, request span and deterministic
per-request node ordinal. `spanOrigin :: Span -> Maybe (Span, Span, Int)` exposes
that provenance. Eq/Ord include the origin so generated nodes sharing text remain
distinct in fact maps. Ordinary spans keep their existing identity and ordering.
Origins store two compact authored anchors, never recursive origin chains; regenerating
a node strips the input origins. Equality and ordering remain bounded O(1).
`sameSpanSource` compares snapshot identity independent of offsets and origin.
Merge preserves equal origins and clears incompatible origins, while retaining
ordinary source bounds. Diagnostic construction adds authored related locations.

- **Q:** Invent offsets for generated nodes? **A:** No. Use a hidden origin identity
  with real bounded spans. _Rationale:_ editor and diagnostic positions remain
  authored while type and body caches distinguish instantiations. _Rejected:_
  negative offsets or synthetic text pretending to be source.

## Algorithm

1. At ingestion, mint an opaque process-unique snapshot identity and store it with source name, decoded text, and strict cached scalar length.
2. Construct a canonical zero-width span at offset zero from an explicit source snapshot.
3. Construct non-negative offsets and reject negative advancement or `Int` overflow before addition.
4. Validate span offsets as non-negative, ordered, and no greater than the cached source length.
5. Merge only spans carrying the same opaque snapshot identity, choosing minimum start and maximum end in O(1).
6. Find the preceding immutable line-start entry and subtract its offset, preserving CRLF positions in logarithmic time.

## Negative Logic (Prohibited Paths)

- Do not expose invalid raw span construction.
- Do not compare/merge spans from different source snapshots, even when their display names match.
- Do not derive structural `Eq` for `Source`, or structural `Ord`/unbounded `Show` for `Span`; these would traverse or reveal source content.
- No mutable line maps or recursive generated-origin chains.
- Do not use `String` indexing.

## Edge Cases

- Empty source permits only span `0..0` and position `1:1`.
- Offset exactly at source end is valid.
- Advancing by a negative amount or beyond `maxBound :: Int` returns `Nothing` without wrapping.
- CRLF counts as one line break for display; lone CR and LF each count as line breaks.
- Combining characters count as scalar columns, not grapheme clusters; renderer may improve display width later without changing semantic spans.
- Every separate `newSource` call creates a distinct snapshot. Spans merge only when derived from the same `Source` value, even when another source has identical name and content.

## Depth

DEPTH 0.61 (MEDIUM). A small interface hides validation and position conventions. Deletion would scatter off-by-one/source-identity policy through every phase. Position lookup uses an immutable line index justified by formatter profiling.

## Span containment

`spanCovers` is exported. It holds when both spans have the same identity and the inner span starts no earlier and ends no later than the outer span.

## Grill Log

- **Q:** Why keep the whole map rather than a line count? **A:** Because a column needs the line's own start. _Rationale:_ knowing which line an offset falls on is half the answer; subtracting the line's start is what gives the column, and storing both costs one entry per line rather than one per character. _Rejected:_ counting newlines on demand, which is what this replaced.
- **Q:** Bytes, scalars, or graphemes for stored offsets? **A:** Unicode scalar indices for v0.1 because Haskell `Text` traversal and lexer semantics align; document artifact tooling conversions later. _Rationale:_ correctness before premature byte-index optimization. _Rejected:_ pretending `Text` offsets are UTF-8 bytes; grapheme indices (wrong for compiler tokens).
- **Q:** Should invalid spans clamp? **A:** No; return `Nothing`. _Rationale:_ clamping hides compiler defects and corrupts diagnostics. _Rejected:_ permissive normalization.
- **Q:** Should each position rescan its text prefix? **A:** No; measured formatter costs justify immutable line starts. _Rationale:_ per-token prefix scans made formatting quadratic. _Rejected:_ repeated prefix folding.
- **Q:** Can offset arithmetic rely on machine `Int` wraparound? **A:** No; validate the delta and remaining headroom before addition. _Rationale:_ wrapped offsets could forge apparently valid spans. _Rejected:_ add first and validate the wrapped result.
- **Q:** Recompute `Text.length` for every span? **A:** No; cache scalar length in the hidden immutable source value. _Rationale:_ lexer token emission must remain linear rather than rescan the source per token. _Rejected:_ repeated full-text length checks; exposing an unchecked cached field.
- **Q:** Materialize a `[Char]` to compute positions? **A:** No; fold `Text` strictly with CRLF state. _Rationale:_ position rendering should allocate no source-sized list. _Rejected:_ `Text.unpack` traversal.
- **Q:** Is display name or source content sufficient identity? **A:** No; `newSource` mints an opaque runtime `Unique` at ingestion and spans copy that compact identity. _Rationale:_ editors reuse names, content equality is O(source), hashes can collide, and caller-supplied numeric IDs are forgeable. _Rejected:_ comparing only `SourceName`; content-backed equality; unchecked IDs; global unsafe counters.
- **Q:** Does IO identity pollute compiler phases? **A:** No; only source ingestion mints identity. _Rationale:_ loading/inserting a source is already a boundary operation, while every consumer receives an immutable value and remains pure. _Rejected:_ source-sized equality in hot paths to preserve a superficially pure constructor.
- **Q:** Rebuild the authored span from its origin? **A:** No; a generated span's offsets already are its authored anchor's.
- **Q:** What must hold for one span to cover another? **A:** Both spans must come from the same text, and the inner span must lie within the outer one.

## Variants

- An immutable `SourceIndex` can provide logarithmic byte/scalar/line conversions without changing `Span` once profiling establishes the need.

## Referenced by

[[src/Pudu/_MOC]] · [[Diagnostic Model]] · [[Token]]

## Type application facts (#846)

`typeArgumentsKey` exchanges a type application's ends, producing an empty
span that covers no offset. Checking records the written type arguments at
that key, so a fact exists for them without any reader pointing into the
original source finding it. Resolved Grill Log: the application's own span
already means the whole expression; an empty reversed span is a stable key
that cannot collide with a reported location.

## Enclosing span (#950)

`enclosingSpan` grows an authored span by one scalar on each side, the span
of a delimiter pair around it. It answers Nothing at the start of a source
and for a generated span, whose origin offsets would no longer agree.

Resolved Grill Log: the constructor stays abstract; callers that need the
delimited form ask for it here instead of doing offset arithmetic.

## Data instance (#976)

`Span` has an opaque `Data` instance, so the core IR, which derives `Data`, can be traversed generically by [[Pudu Backend Permissions]]. The constructor stays hidden; the traversal sees a span as one leaf and never reads its offsets.

## Origin rebinding (#1349)

- `withOrigin :: (Span, Span, Int) -> Span -> Span` gives a span the origin another span had, keeping the span's own bounds. It is used when a stored span with a generated origin is read back.
