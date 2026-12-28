---
type: module
path: "@root/src/Pudu/Compiler/Cache.hs"
fidelity: Active
domain: "[[Compiler Pipeline]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.8
depth_status: DEEP
coupling: 4.0
interface_stability: 0.7
tags: [module, deep, performance, cache, incremental]
aliases: [Compiler Cache]
---

# Compiler Cache

## Purpose

Keep unchanged modules' compiled products across compiler runs, stored under the fingerprint of
everything each was made from, so a lookup finds the product of exactly this input or nothing.

## Interface

```haskell
data ProductCache
disabledCache :: ProductCache
openProductCache :: IO ProductCache            -- root from [[Cache Location]]
openProductCacheAt :: FilePath -> IO ProductCache
openCollectingCache :: Map String ByteString -> IO ProductCache  -- held in memory, no directory
collectedEntries :: ProductCache -> IO (Map String ByteString)
lookupFrontend :: ProductCache -> Source -> IO (Maybe Module)
storeFrontend :: ProductCache -> Source -> Words -> Module -> IO ()
recordWords :: ProductCache -> Source -> Words -> IO ()
sourceWords :: ProductCache -> Source -> IO (Maybe Words)
libraryPack :: FilePath -> FilePath            -- root </> ".products"
lookupChecked :: ProductCache -> ByteString -> Source -> IO (Maybe CheckedProduct)
storeChecked :: ProductCache -> ByteString -> Source -> CheckedProduct -> IO ()
interfaceFingerprint :: ProductCache -> Module -> Maybe ByteString
interfaceKey :: ProductCache -> Source -> IO ByteString
graphFingerprint :: [(Text, ByteString)] -> ByteString
pruneProducts :: ProductCache -> IO ()
```

## Governance

- **Two products.** A *frontend* entry — the parsed module, its interface key and its words from
  [[Compiler Vocabulary]] — is keyed by the source text alone. A *checked* entry — the expanded
  module, what each integer literal became, and the constants folding froze — is keyed by the source
  text and the observed key: the name and interface key of each module the check can see, computed by
  [[Compiler Reach]], together with the lifecycle settings. `sourceWords` supplies a module's words to
  that computation, and a frontend entry stores them beside its interface key.
  `storeFrontend` always records the interface key but writes the tree only when
  `cacheableModule` accepts it, the same ownership rule as `storeChecked`, because expander-generated
  declarations (such as a refinement type's `try` constructor) carry spans with an origin that a
  stored body could not restore.
- **Interface keys are position-free.** They cover a module's imports, body-free exported
  declarations, private type shells, exported constants' annotations, default availability, and
  every exported name, written against a source no module is. They also include full derive and
  macro definitions, compile-time function/member bodies and constant initializers (including
  private ones), because consumers can observe these through expansion or constant folding.
  Editing an ordinary runtime body or moving code leaves
  other modules' checked products reusable; any change another module could observe re-keys them.
  The observed set is what [[Compiler Reach]] computes, so an edit re-checks only the modules that can
  see it, and a new or edited program reuses the checks of every library module it does not change.
- **Only clean products are stored.** A parse or check with any diagnostic is never stored, so every
  diagnostic is produced fresh by the compiler reporting it.
- **Integrity.** Every entry ends with a BLAKE2b digest of its name and its payload, is written to a
  temporary file and renamed into place, and is a miss when it does not verify. A whole entry stored
  under another entry's name is a miss and is compiled again. The same rule holds on disk, in memory,
  in a bundle and in the library's pack. A failed write removes its
  temporary file, and so does a write interrupted part way, as the language server interrupts an
  analysis nobody needs any more. A cache that cannot be opened or written is no cache; compiling never depends on it.
  An entry that passes its digest but cannot be decoded is a miss for most products. For a stored module and a stored
  function body it ends the program with a message that names `PUDU_CACHE=off`, because the digest covers the whole
  payload and the name, and the directory is named by the compiler identity, which includes the version. Such an entry
  means the writer and the reader disagree about the encoding.
- **Isolation.** Entries live under a directory named by the compiler's identity from
  [[Cache Location]], which combines the version and the executable path, size and time; a
  different compiler reads none of them and removes directories it cannot read.
- **Bounded.** A compile that stored something prunes the directory to half of 4096 entries,
  oldest written first, avoiding per-read metadata writes on warm cache hits.
- **In memory.** `openCollectingCache` holds entries in memory instead of a directory, seeded with
  the entries given. A default `pudu build` compiles through an empty one and carries
  `collectedEntries` in the bundle; a bundle starts from one seeded with them. A build with an
  explicitly named runtime leaves these products out because that executable's cache identity is
  unverified. Entries in memory are the same bytes a
  directory holds, digest included, and are verified the same way. A cache in memory has no root, so
  it neither reads nor prunes any directory.
- `PUDU_CACHE=off` disables it; any other value names the root. The root, the setting and the
  digest encoding are defined by [[Cache Location]].
- **Carried products.** Products that came with the library, in the file `.products` in the library
  directory ([[Cache Pack]]), are read before the user's cache directory. They are never written, and a
  file made by another compiler is ignored. They are still used when the cache directory cannot be
  opened, and not used with `PUDU_CACHE=off`. A cache in memory does not read them, so a bundle carries
  every product it needs. [[Pudu CLI Prepare]] writes the file.

## Linkage

- **Requires:** [[Cache Persist]], [[Cache Pack]], [[Cache Location]], [[Source]], [[Type Interface]],
  [[Semantic Interface]], [[Pudu Version]], [[Compiler Vocabulary]], [[Compiler Reach]].
- **Consumed by:** [[Compiler Program]], [[Pudu CLI]].

## Negative Logic (Prohibited Paths)

- No timestamp-based validity; content decides. No stored diagnostics, tokens, resolutions, or
  documentation. No live evaluator state.

## Edge Cases

- A file rewritten with the same length and timestamp is a different key.
- Damaged or truncated entries fall back to source and are replaced.
- Concurrent compilers each rename complete entries into place.

## Grill Log

- **Q:** Key checked products by every module's text? **A:** No; by interface keys. _Rationale:_ a
  body edit would otherwise re-check the whole standard library. _Rejected:_ whole-text graph keys.
- **Q (2026-12-24):** Key checked products by what each module observes? **A:** Yes. A checked product
  is keyed by the modules reached from it by an import or by a mentioned bare name, plus the lifecycle
  settings. _Rationale:_ bare names are installed for the whole program, so a module nobody imports can
  change what a mentioned name means; keying on what is observed keeps reuse across programs.
  _Rejected:_ checking each module against only its imports, which changes what a program means, and
  keying on the whole program, where a new program reuses nothing.
- **Q:** Store only products without diagnostics? **A:** Yes. _Rationale:_ diagnostics may mention
  other modules' positions, which interface keys ignore. _Rejected:_ caching diagnostics.
- **Q:** Where does a bundled program find its products? **A:** In the bundle. _Rationale:_ a bundle's
  identity is its own executable, so the host cache never held its products: every cold start, and
  every start after another Pudu program pruned the directory, compiled all of its modules. A minimal
  HTTP server reached `listen` in 630 ms cold and 920 ms after another program ran, against 105 ms
  warm (#319). _Rejected:_ sharing one directory across identities, which would read products of a
  compiler whose types may differ; pruning by age, which keeps the cold start.
- **Q:** Validate by timestamps? **A:** No; content is hashed. _Rejected:_ mtime/size shortcuts.
- **Q:** Why gate the frontend product on ownership too? **A:** A stored function body is read only
  when first called, so an unreadable span is discovered at run time, not at lookup; refusing the
  write turns it into a cache miss. _Rejected:_ persisting span origins (it would bind the cache to
  other sources' text).
- **Q (2026-12-25):** Does an entry say what it is stored as? **A:** Yes; its digest covers its name.
  _Rationale:_ a partly restored or hand-copied store can hold a whole entry in the wrong place, and its
  payload alone still verifies. _Rejected:_ writing the name inside the payload, which every reader
  would have to take off again.

- **Q (2026-12-25):** Should an entry that verifies but does not decode be a miss, as an entry that fails its digest is?
  **A:** Only for most products. A stored module and a stored function body end the program with a message that names
  `PUDU_CACHE=off`. _Rationale:_ the digest passed, so the bytes are the ones a compiler of this identity wrote; a decode
  failure means the writer and the reader disagree, and a miss would hide that. _Rejected:_ a miss for every undecodable
  entry, which would recompile every run without saying why.

## Measurement

See [[2026-09-21-product-cache]].

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[Compiler Program]] · [[Compiler Verdict]] · [[Cache Persist]] · [[Cache Pack]] · [[Pudu CLI Prepare]] · [[Bundle End-to-End Gate]] · [[Refined Cache Fixture]]

## Deferred generated provenance fence

`storeChecked` first calls [[Syntax Cache Provenance]]. A generated or foreign
span in any declaration or body makes the whole product unstored. A Span marker
alone is insufficient because deferred blocks can pass the top-level read and
fail only when a body is reached. Ordinary cache hits retain lazy decoding.
Integer-kind fact keys obey the same snapshot and origin fence. A disabled cache
performs no provenance traversal, since it stores no product.

- **Q:** Trust top-level decodeWith to validate deferred provenance? **A:** No;
  refuse unsupported syntax before writing. _Rationale:_ cache reuse must not
  turn generated locations into a latent host fault. _Rejected:_ losing origins,
  byte-pattern scanning or eager decoding on every warm read.

Superseded 2026-12-25, refs #1349: generated locations are stored when every source they point into is
listed as a guest of the module, and refused otherwise.

## Compile-time dependency content

The position-free fingerprint includes each derive definition's full body and
its local compile-time dependency content. All module-scope constant initializers,
macro definitions and marked compile-time function/member bodies participate,
so transitive imported compile-time dependencies also change the graph key.
Ordinary runtime helper bodies remain excluded from interface fingerprints.
[[Compile-Time Dependency Closure]] makes them source-key inputs when reachable
from expansion or folding roots, since ordinary pure calls can fold too.

Resolved Grill Log: a body-free trait interface cannot fingerprint generated
code or a frozen consumer constant. Include observable compile-time content using
the existing syntax codec and detached positions; do not hash every runtime body,
discard private compile-time dependencies, lose provenance or serialize diagnostics.
The conservative closure may safely miss after relocation; only interface keys
themselves promise position independence.

## Clean verdicts (#1258)

Resolved Grill Log: `lookupVerdict` and `storeVerdict` keep verdict entries under their own kind
beside frontends and checked products, digest-checked like them; a verdict is replayed by
[[Compiler Verdict]] and never stands in for a product. _Rationale:_ one store, one integrity rule
and one compiler identity cover every reusable result. _Rejected:_ a separate verdict directory,
or a verdict that carries diagnostics.

Verdict entries are named with their own prefix and have their own, larger bound, `verdictLimit`,
apart from products, which are bounded by `entryLimit`. Removing the oldest products never removes
a verdict.

- **Q:** Why a separate bound? **A:** A check of a large project writes several products for every
  file, enough to pass the bound on products, and one shared bound would remove the verdicts that
  same run had just reached. _Rejected:_ one shared bound over products and verdicts.

## Images and hosted products (#1349)

- New exports: `StoredImage`, `StoredModule`, `checkedName`, `hostedName`, `lookupImage` and `storeImage`. `StoredModule` holds the module name, the digest of its text, its product's name and its guests.
- `lookupChecked` and `storeChecked` take a product name and `Sources` in place of a graph key and a source. `storeChecked` answers whether the product was stored.
- An image is kept under the detached cache of [[Compiler Image]], named with the verdict prefix, so it is bounded with verdicts.
- `hostedName` gives a module that holds implementations other modules asked for its own product name, keyed by the graph, the requesters' keys and the declarations given. This changes the earlier rule that such a module is neither read from nor written to the product cache; see [[Compiler Program]].
