---
type: moc
tags: [moc, module, stdlib]
---

# Standard Library Module Map

- [[Std Iter Views]] — optional window, flatten, reverse and product adapters.
- [[Std StringView Search]] — UTF-8 code-unit searches, copy and byte walking.

- [[Std Lanes]] — packed binary64 values with whole-lane native kernels.
- [[Std Db Admission]] — finite capacity wait below pool ownership.
- [[Std Db Lifetime]] — pool connection age and idle limits, with a probe before reuse.

- [[Std Num]] · [[Std Order]] · [[Std Bool]] — primitive numeric, ordering, and boolean capabilities.

- [[Std App Reload]] — automatic watched application page refresh.

- [[Std Meta]] — compile-time field and variant descriptor contracts.
- [[Std Show]] — rendering helpers, the `Show` trait and its derive.

- [[Std Yaml Block]] — raw scalar lines, literal/folded paragraphs, and physical newline chomping.

- [[src/Std/Yaml/Quoted]] — checked single-line YAML quoting and delimiter scans.

- [[Std Html Build]] — persistent fluent nodes with checked destination migration, eager or deferred
  conditionals, and exact rendering delegated to `Std.Html`.
- [[Std Html SSR]] — reusable flat or nested typed shells, text or retained-byte plans, exact
  lengths, output budgets, and pull-based bounded incremental delivery.
- [[Std Html Buffer]] — byte templates with permissive or checked exact-size assembly, opt-in compact
  static blocks, typed failures, and explicitly bounded application-output coalescing.
- [[Std Html Stream]] — prepared safe heads, typed progressive suspense output, deferred producers,
  and retained unchecked compatibility helpers.
- [[Std Http Server Stream]] — chunked HTTP/1.1 transport over raw sockets with early flush.
- [[Std Http WebSocket]] — hardened RFC 6455 handshake and framing codec with CSWSH, smuggling, and DoS defenses.
- [[Std Http Sse]] — hardened WHATWG Server-Sent Events serializer and bounded parser.
- [[Std Auth Jwt]] — hardened HS256 JWT signing and verification immune to `alg: none`, confusion, and timing attacks.
- [[Std Auth OAuth]] — authorization-code client with S256 PKCE, constant-time state checks, refresh carry-over, offline grace and retry backoff.
- [[Std Trace]] — W3C Trace Context Level 1 (`traceparent`) parsing, formatting, and CSPRNG span generation.
- [[Std Http Server Resilience]] — network-aware adaptive delivery, 2G/Save-Data profiles, and 14KB initcwnd budget.
- [[Std Http Server Security]] — defense-in-depth security headers, CSP nonces, and constant-time token verification.
- [[Std Html Media]] — network-adaptive responsive image and media delivery with low-bandwidth budgeting.
- [[Std App IsrCache]] — zero-copy thread-safe byte cache with tag-based invalidation for ISR.
- [[Std Ui Island]] — isolated island elements, client micro-runtime, and zero-JS form fallback.

- [[Std Html Compose]] — fluent persistent content composition with eager or deferred conditionals.

- [[Std BitSet]] — sparse UInt64 membership and block-wise set algebra.
- [[Std BitVector]] — dense 64-bit word packed bit-vector, SIMD bitwise algebra, and hardware scans.
- [[Std Buffer]] — contiguous byte buffer for unboxed scalar manipulation.
- [[Std FlatMap]] — ultra-fast flat hash table with 1-byte control metadata.
- [[Std Column]] — vectorized columnar database storage and SIMD aggregations.

- [[Std Byte Cursor]] — checked binary reads retaining absolute byte positions.
- [[Std Source Buffer]] — LF line indexing and explicit byte-coordinate locations.
- [[Std Symbol Interner]] — persistent, session-local spelling IDs.
- [[Std Text]] — total character-oriented search, trim, pad, split, fold, and comparison helpers.
- [[Std Text Builder]] — persistent fragments with explicit final text materialization.
- [[Std Text Case]] — word splitting and camel, Pascal, snake, kebab, constant and title joins.
- [[Std Text Encoding]] — UTF-8, UTF-16, Windows-1252 and Latin-1 read and written, marks, strict and lossy decoding, guess.
- [[Std Text Grapheme]] — text measured in columns and in the characters a reader sees, cut between those characters at a column count.
- [[Std Text Grapheme Table]] — the generated character tables that [[Std Text Grapheme]] reads, version 16.0.0.
- [[Std Text Normal]] — the four normal forms, case folding, and comparison of texts by both (#1386).
- [[Std Text Normal Table]] — the generated normalization and case folding tables that [[Std Text Normal]] reads, version 16.0.0.

- [[Std Random]] — deterministic generators and OS-backed secure bytes.
- [[Std Order]] — equality, ordering, and hashing contracts.
- [[Std Bits]] — fixed-width integer bit operations and generic width-aware helpers.
- [[Std HashMap]] — persistent indexed lookup with deterministic insertion order.
- [[Std Bytes]] — compact byte sequences, binary reads/writes, and text codecs.
- [[Std MessagePack]] — MessagePack values with shortest-form encoding, refusals, a depth limit, and timestamp extensions.
- [[Std Compress Gzip]] — RFC 1952 GZIP compression, multi-block DEFLATE streaming, IEEE 802.3 CRC-32, and HTTP middleware.
- [[Std Compress Codec]] — gzip members and CRC-32 over plain bytes, below every protocol, with no HTTP dependency.
- [[Std Csv]] — quoted separated-row and header-table parsing/rendering.
- [[Std Toml]] — TOML 1.0 configuration with exact numeric/time spellings.
- [[Std Yaml]] — the configuration subset of YAML, refusing anchors, tags, and merge keys, with bounded nesting.
- [[Std Glob]] — path patterns with segment-bound `*`, crossing `**`, sets, and a linear matcher.
- [[Std Regex]] — compiled regular expressions with a step bound and bounded group nesting.
- [[Std Toml Read]] — turning configuration text into that model.
- [[Std Toml Scan]] — the lexical layer beneath the reader.
- [[Std Path]] — host-aware lexical path construction and decomposition.
- [[Std Uuid]] — byte-backed deterministic v4/v7 identifiers.
- [[Std Bench]] — repeated measurement and distribution summaries.
- [[Std Time Format]] — civil arithmetic and RFC/protocol time codecs.
- [[Std Time Format Civil]] — proleptic Gregorian day arithmetic.
- [[Std Time Format Header]] — strict HTTP-date forms and date name tables.
- [[Std List]] — array operations beyond the built-in methods, with a native stable sort.
- [[Std Graph]] — directed graphs, walks, orders, and groups.
- [[Std Concurrent]] — joinable host-thread work.
- [[Std Concurrent Future]] — typed results from other threads, with races, all-settled, and deadlines.
- [[Std Concurrent Cancel]] — cooperative cancellation tokens with inherited deadlines.
- [[Std Concurrent Pool]] — a fixed set of workers behind a bounded queue.
- [[Std Concurrent Coordinate]] — semaphores, latches, wait groups, and run-once values.
- [[Std Concurrent Flight]] — single flight: concurrent callers for one key share one run and its answer, nothing kept.
- [[Std Concurrent Retry]] — retries with capped backoff and jitter.
- [[Std Concurrent Scope]] — sibling tasks that succeed together, cancel together, and never outlive the call.
- [[Std Channel]] — bounded typed queues with closure, `OneShot`, `Watch`, and `selectTwoWithin`.
- [[Std Sync]] — runtime mutexes, atomic cells, C11 lock-free `AtomicInt`/`AtomicBool`, and writer-preference `RwLock`.
- [[Std Io Stream]] — composable `Reader`/`Writer` traits, bypass-copy `BufReader`/`BufWriter`, `LimitReader`, `TeeReader`, and bounded `copy`.
- [[Std Concurrent Timer]] — cancellable sleep and drift-free monotonic `Ticker`.
- [[Std Net]] — streaming-first TCP listeners and connections.
- [[Std Tls]] — connections whose contents only the two ends can read.
- [[Std Db Protocol]] — PostgreSQL v3 wire framing and fields.
- [[Std Db Schema]] — columns as names the compiler knows, so an editor offers them.
- [[Std Db Query Shape]] — putting a statement together out of more than one table.
- [[Std Db Store]] — a program's own values kept and read back, with nothing left unread.
- [[Std Db Stream]] — one statement's rows read in bounded batches on an open portal.
- [[Std Db Repository]] — rows as the program's own values, naming the column when one is wrong.
- [[Std Db Query]] — statements in which a value cannot become part of what runs.
- [[Std Db Migrate]] — bringing a schema to what the program expects, once and never half way.
- [[Std Db Session]] — becoming a connection, and one message across it at a time.
- [[Std Db]] — queries, rows, transactions, and pools over a session.
- [[Std App]] — the program as a value: what starts it, and what stops it.
- [[Std Mobile App]] — declarative mobile MVU application loop and fluent view builders.
- [[Std Mobile Platform]] — typed codecs and constants for keyboard, network reachability, WebSockets, biometrics, local notifications, screen wake-lock, blur, deep links, and permissions.
- [[Std Html]] — a page as a value, with typed eager or deferred conditional construction.
- [[Std Html Bounded]] — iterative HTML rendering that stops at an exact UTF-8 output budget.
- [[Std Html Memo]] — rendered fragments kept by key in a shared cache, built and rendered once.
- [[Std Validate]] — saying what is wrong with everything that is wrong, once.
- [[Std Ui Live]] — a screen held on the server, sending what changed.
- [[Std Ui Theme]] — color roles, spacing, type scale, light and dark, and contrast audits.
- [[Std Ui Motion]] — transitions with easing curves and springs, retargetable mid-flight.
- [[Std Ui History]] — undo and redo over whole states.
- [[Std Ui Virtual]] — the rows of a long list a viewport shows.
- [[Std Ui Keymap]] — shortcut chords to commands, per platform, with menu labels.
- [[Std Ui Controls]] — accessible buttons, toggles, steppers, pickers, progress, and fields, with their updates.
- [[Std Ui Navigation]] — page stacks, tabs, split views, sheets, alerts, and confirmations.
- [[Std Ui Preferences]] — settings saved atomically in the platform's per-user directory.
- [[Std Ui Menu]] — menu bars as data, drawn with shortcuts and checked against the keymap.
- [[Std Ui Gesture]] — taps, long presses, and drags recognized from pointer phases.
- [[Std Ui Clipboard]] — the system clipboard's text, read and replaced.
- [[Std Ui Selection]] — single, range, and toggle selection over list rows, keyboard-driven.
- [[Std Ui Grid]] — cells in equal flexible columns, with row and column arithmetic.
- [[Std Ui Draw]] — exact-pixel strokes, polylines, and outlines over the canvas.
- [[Std Ui]] — screens as functions from state to view, and the difference between two.
- [[Std Ui Canvas]] — bounded Pudu-native RGBA software rendering for application UI.
- [[Std Ui Layout]] — declarative views placed in two passes, with accessibility and damage.
- [[Std Ui Screen]] — state, view, and update driven by routed input with damage-only repaint.
- [[Std Ui Text]] — an original bitmap face: measuring, wrapping, and drawing into the canvas.
- [[Std Ui Desktop]] — bounded plans and explicit sessions for real desktop window presentation.
- [[Std Ui Accessible]] — the accessibility snapshot a window is given, and the platform's report of it.
- [[Std Audio]] — exact 16-bit PCM, rational time, Q15 gain, saturating mix, and bounded WAV.
- [[Std Audio Graph]] — a stateless pull-model render graph over bounded, slice-independent renders.
- [[Std Audio Device]] — bounded PCM playback plans with exact completion and typed target failures.
- [[Std Video]] — exact fractional rates and timestamps, ordered picture tracks, and audio alignment.
- [[Std Fs]] — atomic replacement, claimed temporary names, permissions, and link-aware containment.
- [[Std Crypto]] — named digest families, keyed digests, constant-time comparison, and sealing.
- [[Std Mail]] — a message a program sends, which cannot carry more than it says.
- [[Std Mail Smtp]] — native RFC 5321 client transport over streaming TCP with AUTH LOGIN/PLAIN and multi-line reply parsing.
- [[Std App Cache]] — keeping an answer for a while, and saying when it is old.
- [[Std App Locale]] — saying the same thing in the language the reader asked for.
- [[Std App Work]] — the work a service does when nobody asked.
- [[Std App Trace]] — following one piece of work across every service that touched it.
- [[Std App Session]] — remembering who somebody is, under a name nobody else may choose.
- [[Std App Password]] — a password kept in a form that proves it without holding it.
- [[Std App Secret]] — secrets protected from unintended disclosure with explicit redaction.
- [[Std App Flag]] — value-based feature flags with percentage and allowlist targeting.
- [[Std App Problem]] — RFC 9457 problem bodies, validation reports as 422, and a uniform failure step.
- [[Std App Page]] — keyset cursor pagination with bounded sizes and `Link` headers.
- [[Std App Idempotency]] — replayed answers for repeated `Idempotency-Key` requests.
- [[Std App Events]] — ordered in-process publish/subscribe and an outbox drained after commit.
- [[Std App OpenApi]] — OpenAPI 3.1 descriptions checked against the router that serves them.
- [[Std App Audit]] — tamper-evident structured security audit logging with SHA-256 hash chaining.
- [[Std App Access]] — a route that decided nothing cannot be written.
- [[Std App Tenant]] — multi-tenant isolation, noisy-neighbor mitigation, and quota admission control.
- [[Std App Totp]] — RFC 6238 time-based one-time passwords for multi-factor authentication.
- [[Std App Jwt]] — RFC 7519 JSON Web Tokens with HS256 HMAC signing and constant-time claims validation.
- [[Std App Metrics]] — what a program reports about itself, with bounded label cardinality.
- [[Std App Bind]] — what a request carries, as a typed value or a refusal.
- [[Std App Health]] — restarting and receiving traffic, kept apart by the types.
- [[Std App Config]] — where a setting comes from when four places could supply it.
- [[Std Http Client]] — sending a request somewhere and reading what comes back.
- [[Std Http Multipart]] — reading a form that carried files, without letting the sender choose where they go.
- [[Std Http Safe]] — the judgements a server makes before it believes a request.
- [[Std Http Server]] — reading requests off connections and answering them.
- [[Std Http Server Lambda]] — driving an invocation runtime directly from Pudu.
- [[Std Http Server Guard]] — the steps that make a service safe before anyone asks.
- [[Std Http Server Socket]] — a connection that stays open, and who may open one.
- [[Std Http Server Route]] — which handler answers a request, and what it is given.
- [[Std Http Server Deliver]] — how an answer reaches a connection, and how its body is framed.
- [[Std Http Server Flow]] — bodies written while they are sent: a producer, server-sent events, and a file.
- [[Std Http Server Talk]] — a WebSocket conversation a route answers with.
- [[Std Http Server Reply]] — the answers a handler gives.
- [[Std Http]] — pure HTTP protocol values and transformations.
- [[Std Http Message]] — HTTP message parsing, rendering, length validation, and chunk decoding.
- [[Std Result]] — recoverable-result combinators and collection traversal.
- [[Std Iter]] — open sequence protocol with chainable default adapters and terminals.
- [[Std Span]] — non-owning window onto an array, narrowed and walked in place.
- [[Std MdSpan Layout]] — checked shape metadata and layout certificates.
- [[Std MdSpan]] — non-owning multidimensional array view with layouts and slicing.
- [[Std StringView]] — byte-addressed UTF-8 view with constant-time size and slicing.
- [[Std Index]] — the `[]` protocol: `Index` and `IndexMut`, with tuple or array keys for several indices.
- [[Std Memory]] — offset allocators: the `Resource` protocol, a monotonic arena and a block pool.
- [[Std Option]] — optional-value combinators, conversions, and collection helpers.
- [[Std Text Parse]] — positioned parser combinators and numeric/text readers.
- [[Std Io]] — portable console, filesystem, directory, and path operations.
- [[Std Out]] — a printer as a value, carrying how output is written.
- [[Std Fmt]] — a shaping spec as a value, carrying how one is shaped before that.
- [[Std Test]] — checks and suites as values, and a report that says what failed.
- [[Std Test Property]] — generated values with shrinking, seeded so a failure repeats.
- [[Std Log]] — a logger as a value, carrying a level, a name, fields, and a format.
- [[Std Process]] — subprocess results and convenience projections, and a program lookup that runs nothing.
- [[Std Process Words]] — POSIX command-line quoting and splitting, with no expansion.
- [[Std Env]] — arguments, environment, portable locations and monotonic time.
- [[Std Time]] — instants, durations, calendar conversion, and clocks.
- [[Std Cron]] — five-field schedule expressions, matching, and the next firing minute in UTC.
- [[Std Stats]] — descriptive statistics, percentiles, correlation, histograms, and a streaming accumulator.
- [[Std Base32]] — RFC 4648 standard and extended-hex base32, and Crockford's, read strictly.
- [[Std Pem]] — armored certificate and key blocks, read and written.
- [[Std Checksum]] — CRC-32, CRC-32C, CRC-64, and FNV-1a over bytes, chained a chunk at a time.
- [[Std Human]] — byte sizes and durations read and written, ordinals, plurals, and relative time.
- [[Std Dotenv]] — environment files read into ordered entries, expanded, and rendered back.
- [[Std Term]] — terminal colour and styling sequences, stripping, and cursor control.
- [[Std Json]] — deterministic JSON parsing, rendering, lookup, and updates.
- [[Std Json Pointer]] — RFC 6901 addresses: read, add, remove, and replace one value of a document.
- [[Std Json Patch]] — RFC 6902 patches, RFC 7396 merge patches, and the difference between two documents.
- [[Std Xml]] — XML elements, attributes, text, and CDATA with bounded nesting and refused DTDs.
- [[Std Site]] — the build step a web application calls: pages in parallel, per-host layout and routing.
- [[Std Semver]] — semantic version parsing, ordering, and selection.
- [[Std Url]] — pure URL parsing, rendering, queries, and percent encoding.
- [[Std Ip]] — IPv4 and IPv6 addresses, canonical rendering, classification, and network prefixes.
- [[Std Math]] — generic total numeric algorithms.
- [[Std Math Float]] — high-performance IEEE-754 trigonometry, logarithms, exponentials, hyperbolic functions, and constants.
- [[Std IntMap]] — high-performance bitwise Patricia Trie integer map inspired by Haskell Data.IntMap.
- [[Std IntSet]] — high-performance bitwise Patricia Trie integer set inspired by Haskell Data.IntSet.
- [[Std Tree]] — a value with trees beneath it, with orders, paths, and pruning.
- [[Std Mappable]] — a trait over the container, so one definition serves several.
- [[Std SortedMap]] — a map ordered by the caller's comparison, with neighbour and range queries.
- [[Std LinkedMap]] — a map that iterates in the order its keys were first inserted.
- [[Std EnumMap]] — a total map over a fixed key domain.
- [[Std BiMap]] — a pairing readable from either side, kept a bijection.
- [[Std MultiMap]] — many values under one key, with the empty-key bookkeeping done.
- [[Std MultiKeyMap]] — a two-part key with lookup by the whole key or either part.
- [[Std LruCache]] — a bounded map that discards what has gone longest unused.
- [[Std PrefixTrie]] — text keys held by their characters, searchable by prefix.
- [[Std Archive Tar]] — POSIX USTAR archive streaming encoding, decoding, and entry extraction.
- [[Std BloomFilter]] — probabilistic set membership with zero false negatives and double hashing.
- [[Std Mime]] — MIME Media Type parsing, extension registry, and HTTP Accept negotiation.
- [[Std Diff]] — Myers O(ND) sequence difference, Unified Diff format, and Levenshtein metric.
- [[Std FenwickTree]] — Binary Indexed Tree for prefix sums, point updates, and binary lifting search.
- [[Std RingBuffer]] — bounded power-of-two circular FIFO buffer with branchless bitmask wrapping.
- [[Std SlotMap]] — items under generational keys, where a removed key never finds a later item.
- [[Std Varint]] — variable-length integer encoding (ULEB128 and signed ZigZag SLEB128).
- [[Std DisjointSet]] — flat-array Union-Find with iterative path halving and union-by-rank.
- [[Std Murmur3]] — hardware-oriented non-cryptographic hash function with word rotations and bit avalanche.
- [[Std RateLimiter]] — fixed-point integer token bucket traffic shaper with burst allowance.
- [[Std Hex]] — low-level Base16 hexadecimal encoder, decoder, and validator.
- [[Std Adler32]] — RFC 1950 Adler-32 unrolled checksum and rolling stream hash.
- [[Std RadixSort]] — linear-time O(N) hardware radix sort for 64-bit integers.
- [[Std Sort]] — general-purpose stable sorts built on `sortBy`: `qsort`, `qsortBy`, `qsortOn`, `qsortDesc`, `nthElement`, `partition`, and `dedupSorted` (#1061).
- [[Std ByteOrder]] — hardware byte-swapping and big/little-endian binary codecs.
- [[Std SipHash]] — keyed SipHash-2-4 hash function for HashDoS collision protection.
- [[Std IntervalTree]] — augmented 1D interval tree for stabbing and overlap queries.

- [[Std Db ConnectionString]] — explicit PostgreSQL URI settings and socket/pool opening.
- [[Std App Database]] — application-owned pools and bound queries.

- [[Std Db Driver]] — backend-neutral clients, typed values and explicit driver selection.
- [[Std Db Postgres]] — PostgreSQL adapter for the shared driver contract.

- [[Std Db Sqlite]] — embedded SQLite prepared statements through the shared driver contract.

- [[Std Db Row]] — typed backend-neutral result access and cardinality-aware mapping.

## Desktop applications

- [[Std Desktop Chrome]] · [[Std Desktop Window]] — tracked window state and permissioned controls.
- [[Std Desktop Reload]] — frontend change classification.

- [[Std Desktop Webview]] · [[Std Desktop Records]] — windows, views, commands, events, requests.
- [[Std Desktop Protocol]] — the `pudu://app/` origin and asset archives.
- [[Std Desktop Ipc]] · [[Std Desktop Shape]] · [[Std Desktop Bridge]] — typed commands, streams, events and generated TypeScript.
- [[Std Desktop Session]] — system-browser sign-in on a loopback redirect, refresh tokens kept in the vault, renewal and revocation.
- [[Std Desktop Auth]] — operating-system user verification (biometrics or account password, Windows Hello, polkit) answered as Verified, Cancelled, Unavailable or Failed.
- [[Std Desktop Capability]] · [[Std Desktop Plugin]] — deny-by-default grants and permissioned plugins.
- [[Std Desktop App]] — the run loop, development reload and reserved commands.
- [[Std Desktop Native]] — menu bars, dialogs and native surfaces beside WebViews.
- [[Std Desktop Update]] · [[Std Desktop Delta]] · [[Std Crypto Sign]] — signed, patched, rolled-back updates.
- [[Std Desktop Bundle]] · [[Std Desktop Bundle Config]] · [[Std Desktop Bundle Binary]] · [[Std Desktop Bundle Mac]] · [[Std Desktop Bundle Linux]] · [[Std Desktop Bundle Rpm]] · [[Std Desktop Bundle Windows]] — packages for every platform.
- [[Std Desktop Cli]] · [[Std Desktop Cli Template]] — `pudu desktop`.

## Referenced by

[[src/_MOC]] · [[architecture/STDLIB]]

- [[Std Net Bounded Read]] — shared-deadline delimiter and exact reads.


## TLS and binary response integration

[[Std Mail Smtp]] requires explicit destination and EHLO identity; verified implicit TLS and required
STARTTLS use [[Std Tls]]. [[Std Compress Gzip]] delegates to [[Eval Compress]] and emits binary
[[Std Http]] responses through [[Std Http Message]] and [[Std Http Server]].

- [[Std Db Challenge]] — bounded authentication challenge admission.

- [[Std Binary]] — derived binary encoding and framed typed decoding.

## Native mobile (#909)

- [[Std Mobile View]] — pure mobile view tree and its instruction stream.
- [[Std Mobile Host]] — foreign apply and wait calls for the mobile host.
- [[Std Mobile Stream]] — pure encoder of the view stream instructions (#914).
- [[Std Mobile Theme]] — color roles, text styles and appearance as a pure theme value and its stream (#923).
- [[Std Mobile Gesture]] — recognizer kinds, phases and the decoding of gesture events (#930).
- [[Std Mobile Scene]] — scene size, size classes and lifecycle phases decoded from host events (#930).
- [[Std Mobile Access]] — accessibility traits as a mask, with hints and values (#930).
- [[Std Mobile Feedback]] — alerts, action sheets and haptics as commands with a reported choice (#930).
- [[Std Mobile System]] — open, share, clipboard and status bar as commands with reported answers (#974).
- [[Std Mobile Storage]] — plain and secure key-value storage as commands with a reported read (#980).
- [[Std Mobile Device]] — device facts, network reachability and keep-awake as commands and answers (#983).
- [[Std Mobile Location]] — location requests and position answers, one-shot and tracked (#986).
- [[Std Mobile Notify]] — local notification requests, scheduled by delay and cancelled by id (#989).
- [[Std Mobile Auth]] — device-owner confirmation request (#989).
- [[Std Mobile Media]] — in-app browser, speech and image picking requests (#989).
- [[Std Mobile Pick]] — contact, document and photo pickers, audio recording and the contact decoder (#991).
- [[Std Mobile Compose]] — calendar event, mail and message sheets, share and review requests (#994).
- [[Std Mobile Paging]] — pure window start helper moved out of the view (#989).
- [[Std Mobile Request]] — instruction writers for codes 63 to 73 (#989).
- [[Std Num]] — `parseInt` and `parseIntIn`, the public integer parser shared by the standard library (#980).
- [[Std Mobile Events]] — host event decoding behind the mobile wait.
- [[Std Mobile Navigation]] — native page stack and page sheet model.
- [[Std Mobile Resource]] — pure table of keyed network requests, retries and the commands for the host.
- [[Std Mobile Memo]] — keyed constructor of memoized subtrees for the view stream, with a `@static_function` render type.
- [[Std Mobile Control]] — value controls (slider through color well) as built and changed instruction words, with normalization (#934).
- [[Std Mobile Secure]] — hardware-backed encrypted Keychain/KeyStore, battery/thermal telemetry, and privacy-preserving media picker (#1077).
- [[Std Mobile Spring]] — pure damped harmonic spring physics solver for 120 Hz GPU-composited animations (#1051).
- [[Std Mobile Canvas]] — pure fixed-point 2D vector display-list builder for native GPU Canvas surfaces (#1057).
- [[Std Mobile Essentials]] — typed helpers for sandboxed dirs, locale, custom fonts, fast prefs, keyboard input modes, and accessibility announcements/queries (#1065).
- [[Std Mobile Input]] — typed keyboard, return key, capitalization, masking, correction and length limit for text controls (#1108).
- [[Std Mobile Text]] — label text flow: line limit, ellipsis, line-breaking strictness and break opportunities as one TEXT_FLOW (#1193).
- [[Std Mobile Unavailable]] — refused mobile requests decoded from the unavailable event, with the reason and the request names (#1301).
- [[Std Mobile Permission]] — closed permission kinds and states, and the request commits for them (#976).

## Typed Web Styling & Client Scripting (#1075)

- [[Std Web Style]] — typed, autocomplete-first CSS stylesheet DSL with cascade layers, logical properties, container queries, `@scope`, and `light-dark()` theming.
- [[Std Web Style Extended]] — extended CSS APIs: anchor positioning, `@starting-style`, scroll-driven animations, `color-mix(in oklab)`, `line-clamp`, `content-visibility`, and shadow-boundary selectors.
- [[Std Web Script]] — typed, autocomplete-first client-side DOM behavior and script compiler with automatic escaping, `replaceChildren()`, `CustomEvent`, and CSP-nonce script emission.
- [[Std Web Script Runtime]] — extended ES2023+ and Web Platform builders: async/await, `try/catch`, `scheduler.yield()`, `Promise.withResolvers()`, `AbortSignal.any()`, `TextEncoder`/`TextDecoder`, `Trusted Types`, and Web Components / Declarative Shadow DOM.
- [[Std Web Script Text]] — lexical checks and literal encoding for emitted JavaScript: quoted literals, reserved-word-aware binding names, and breakout guarding.
- [[Std Web Script Tree]] — the typed JavaScript syntax tree: expressions, statements, patterns, classes, modules.
- [[Std Web Script Emit]] — renders the tree to compact JavaScript, parenthesizing operators and dispatching kinds through const tables.
- [[Std Web Script Page]] — external scripts with loading modes and integrity, import maps, module preloads, and escaped JSON data blocks.
- [[UsesWebScriptPort]] — port fixture rebuilding a real component library page script with the typed tree, checked for identical DOM effects.
- [[Std Web Style Property]] — every CSS property name as a sum type, for completion from `Property.` onward.
- [[Std Web Style Select]] — selector builders: attribute values quoted and escaped, `:where`, `:is`, `:has`, `:not`, and focus and disabled states.
- [[Std Web Style Merge]] — stylesheet deduplication that keeps the last copy of a repeated statement and preserves fallback declarations.
- [[Std Web Style Props]] — flat optional-field record of common properties, rendered in a fixed field order.

## Mirrored source pages

### Std

- [[Std Android]]
- [[Std Arch]]
- [[Std Args]]
- [[Std Bsd]]
- [[Std C]]
- [[Std Char]]
- [[Std Darwin]]
- [[Std Decimal]]
- [[Std Deque]]
- [[Std Embedded]]
- [[Std Function]]
- [[Std Heap]]
- [[Std Lifecycle]]
- [[Std Linux]]
- [[Std Map]]
- [[Std NonEmpty]]
- [[Std Os]]
- [[Std Posix]]
- [[Std Set]]
- [[Std Signal]]
- [[Std Tuple]]
- [[Std Windows]]

### Std/App

- [[Std App Otlp]]

### Std/Archive

- [[Std Archive Zip]]

### Std/C

- [[Std C Errno]]
- [[Std C Limits]]
- [[Std C Math]]
- [[Std C Stdatomic]]
- [[Std C Stdbit]]
- [[Std C Stdckdint]]
- [[Std C Stdio]]
- [[Std C Stdlib]]
- [[Std C String]]
- [[Std C Time]]
- [[Std C Types]]

### Std/Db/Sqlite

- [[Std Db Sqlite Native]]

### Std/Http

- [[Std Http Retry]]

### Std/Mobile

- [[Std Mobile Calendar]]
- [[Std Mobile Contacts]]
- [[Std Mobile FileTransfer]]
- [[Std Mobile Font]]
- [[Std Mobile Haptics]]
- [[Std Mobile KeepAwake]]
- [[Std Mobile Localization]]
- [[Std Mobile Network]]
- [[Std Mobile Plugin]]
- [[Std Mobile Reminders]]
- [[Std Mobile Style]]
- [[Std Mobile Updates]]

### Std/Posix

- [[Std Posix Dlfcn]]
- [[Std Posix Mman]]
- [[Std Posix Resource]]
- [[Std Posix Signal]]
- [[Std Posix Socket]]
- [[Std Posix Stat]]
- [[Std Posix Time]]
- [[Std Posix Unistd]]
- [[Std Posix Utsname]]

### Std/Sys

- [[Std Sys Native]]

### Service release modules

- [[Std App Cached]] — answers kept in a shared store under a group name, one making of each answer at a time.
- [[Std App Jobs]] — work accepted now and done later, kept where a restart does not lose it.
- [[Std App Jobs Crew]] — the workers that run a queue's jobs, their claims, keep-alive and stop handling.
- [[Std App Jobs Table]] — the job queue kept in a database table shared by every instance.
- [[Std App Limit]] — counts asks per route across instances and refuses those above the rate.
- [[Std App Sessions]] — sessions every instance can read, held in a shared store, with the browser holding only a random name.
- [[Std App Settings]] — configuration read as a declared type, with every wrong setting reported at once.
- [[Std App Shared]] — short texts under names with a time to live, shared by every holder of the same store.
- [[Std App Shared Memory]] — a shared store held inside one process, for one instance and for tests.
- [[Std App Shared Pace]] — the arithmetic of a rate, shared by every store.
- [[Std App Shared Table]] — a shared store kept in a database table.
- [[Std App TestClient]] — a test browser that calls an application in process with no port, keeping cookies and following redirects.
- [[Std App TestClient Jar]] — the cookies one test browser holds, updated by each answer.
- [[Std App TestClient Line]] — both ends of a WebSocket conversation held in one test.
- [[Std App Typed]] — requests read as a declared type, with every problem reported in one answer.
- [[Std App Typed Texts]] — named texts such as query values and form fields read as the JSON a declared type decodes.
- [[Std Auth Bearer]] — admits requests carrying a token a provider signed, without a session.
- [[Std Auth ClientProof]] — how an application proves to a provider which application it is.
- [[Std Auth Keys]] — holds the keys a provider publishes and verifies a token against the key it names.
- [[Std Auth Oidc]] — signs people in through an OpenID Connect provider.
- [[Std Auth SignIn]] — carries a sign-in from one instance to a provider and back.
- [[Std Concurrent Breaker]] — stops calling something that keeps failing, shared by every caller, and retries after a rest.
- [[Std Concurrent Renewed]] — a value someone else publishes, served while fresh and renewed without blocking readers.
- [[Std Http Client Answer]] — reads one HTTP response from a wire, with the body's end as its framing states.
- [[Std Http Client Pool]] — keeps finished connections by origin for reuse.
- [[Std Http Client Wire]] — one transport interface for every scheme the client may use.
- [[Std Http Multipart Reader]] — reads a multipart form as its bytes arrive, in any division.
- [[Std Http Precondition]] — decides whether a request still wants a resource, given the version the client holds.
- [[Std Http Range]] — reads a Range header against a body's size and states the bytes it asks for.
- [[Std Http Server Arrival]] — turns connection bytes into a request: head, body framing, and refusals.
- [[Std Http Server Files]] — answers requests with files from disk, whole or in requested parts, read in chunks.
- [[Std Http Server Intake]] — reads a request body as a route asks for it, with framing and a limit.
- [[Std Http Server Proxy]] — gives each request its real client address, scheme and host behind trusted proxies.
- [[Std Http Server Upload]] — keeps an uploaded body on disk as it arrives.
- [[Std Http Service]] — describes another service the program calls, once: address, timeouts, retries and reuse.
- [[Std Json Rules]] — rules on a declared type's fields, checked once a value is read, reporting every broken rule.

