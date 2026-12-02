---
type: architecture
status: PROPOSED (pending Architect approval)
tracking: "#1084"
tags: [architecture, api, lifecycle, packages, versioning, tooling]
aliases: [API Lifecycle, API-LIFECYCLE]
---

# API Lifecycle

Status: proposed, pending Architect approval. Tracking issue #1084. The decision record is [[ADR-0032-api-lifecycle]].

## Purpose

A Pudu program that depends on a library must be able to learn, from the compiler and from the library's own source, which declarations exist in which release, which are still experimental, which are deprecated and what replaces them, and which have been removed. Today none of that is written anywhere in source. The only stored lifecycle data is a removal policy for the standard library, and the compiler does not read it. Ark is waiting on a stable designation that this data would provide.

This page designs the lifecycle metadata: declared attributes in source, the target version a program claims to support, the removal ledger, a versioned metadata export and a compatibility check. Every claim about the current code cites its file and line, and every number that is not yet measured is marked as owed.

## A. Executive summary

1. Lifecycle is expressed with Pudu's own declared attributes, nothing else: `@since("0.1.4")`, `@unstable("mobile")`, `@stabilized("0.2.0")`, `@deprecated("0.2.0", "note")` and `@use_instead("Std.Path.joinAll")`. These are ordinary `export attribute` declarations in a new `Std.Lifecycle` module, so misuse already fails under E3104/E3105/E3106.
2. There is no `@stable` attribute. An exported declaration without `@unstable` is stable, so "stable and unstable at once" cannot be written. The only remaining conflict is `@unstable` together with `@stabilized`, and that is a single rule.
3. Optional and named parts become separate attributes, because Pudu attributes take a fixed number of positional literals (`src/Pudu/Type/Check/Attribute.hs:84`).
4. `since` is measured in the owning package's version: the compiler version for `Std` and `Ark`, which ship with the compiler (`wiki/architecture/PACKAGES.md:485`), and the `[package] version` for everything else. Third-party packages get the feature without extra work.
5. The target version is not a new flag. It is the lower bound of `package.language`, which the manifest already has (`wiki/architecture/PACKAGES.md:92`, `src/Pudu/Compiler/Manifest.hs:468`). For a dependency it is the lower bound of its `[dependencies]` requirement. Without a bound, no availability check runs.
6. Unstable use is a warning (W3006) unless the manifest opts in with `[unstable] features = [...]`. Deprecated use is a warning (W3005). Both work with the existing `[lint] allow` and `// pudu-lint: allow-next` controls (`src/Pudu/Lint/Config.hs`). The existing `pudu lint`, which fails on any warning, is the "deny" mode. No `--deny` flag is added.
7. Removed APIs live in a data ledger rather than in tombstone declarations. `api-lifecycle.json`, which already exists with schema 1 and is enforced in CI (`scripts/api-lifecycle.py`), becomes schema 2 and ships in `lib/`. The compiler reads it only on the failure path for unresolved names, which turns E2010/E2013/E3033 into a precise "removed in X; use Y". It is designed to cost nothing on success; that is a requirement checked in section F, not a measured fact.
8. The existing `pudu api --json` command (`app/Main.hs:1439`) grows into the versioned metadata export (`"schema": 2`). `pudu api check --baseline <file>` diffs two exports using the breaking-change rules for Pudu records, sums, traits, defaults and derive-visible attribute changes.
9. Lifecycle is collected once, in formation, beside `declaredAttributes` (`src/Pudu/Type/Env.hs:187`), and stored sparsely in module interfaces. Use sites are designed to pay one `Map` lookup, and only against modules whose active table is non-empty for the target, which is expected to be the common case of none.
10. Backfill comes from the four real tags v0.1.0 to v0.1.3, using each tag's own `pudu api --json`. Everything added since is `@since("0.1.4")`. `Std.Mobile.*` and `Ark.*` start `@unstable` at module level.

## Implementation status

- Phase 1, done: attribute admission on every declaration kind, including constants and module headers. E1064 is decided in the checker by the attribute's declaring module.
- Phase 2, done: `Std.Lifecycle` schemas always declared in every module, lifecycle collection with inheritance from module header to members, and diagnostics E3107 to E3111.
- Phase 3, done: W3005 (deprecated use) and W3006 (unstable use) through [[Lifecycle Use]]; `[unstable] features = [...]` read from `pudu.toml` by [[Lifecycle Settings]]; a post-pass over imported items, qualified values and qualified types. Qualified variant constructors such as `View.Label` are not judged, because the use pass looks up top-level names only. Method, field and pattern uses are not yet covered.
- Phase 4, done for Std and Ark: a use of a declaration whose `since` is newer than the lower bound of `package.language` is E3113, raised before W3006 and W3005. Dependency requirement bounds are pending.
- Phase 5, done: E3114 for an unresolved name that a ledger lists as removed, through [[Lifecycle Ledger]]. Both the library ledger (`packages/pudu/v0.1/lib/lifecycle.json`) and the package ledger are read. The `pudu api removed` command and moving the repo-root `api-lifecycle.json` into `lib/` remain pending with phase 9.
- Phase 6, done: `pudu api --json` emits schema 2 with documentation shape, lifecycle and members through [[Cli Api]]. Member declaration order and index are pending.
- Phase 7, done: lifecycle in `pudu doc --json` ([[Doc Json]]) and in the HTML badges ([[Doc Site]]); a hover lifecycle line and completion tags with `sortText` ([[Lsp Feature]]); the deprecated diagnostic tag on W3005 ([[Lsp Diagnostics]]). Shared field encoding is [[Lifecycle Json]]; the escaper is [[Json Escape]].
- Within D.11, still pending: search filters `stability:` and `since:` in the documentation search; hiding completions unavailable for the target; the "Replace with" code action on W3005. The target and the code action each need manifest settings in the language server.
- Phase 8, done for `since` and module-level `@unstable`: the backfill of [[scripts/lifecycle-backfill]] changed 337 files (565 lines), dating 5859 exports from the release tags with the next release `0.1.4`. The CI gate [[test/api-since]] keeps every Std and Ark non-derive export dated. W3007 (missing `since`) is raised for packages that set `[api] since = "required"`. All 31 `Std.Mobile.*` modules carry `@unstable("mobile")` and all 55 `Ark.*` modules carry `@unstable("ark")` in their headers. The header lifecycle applies to every declaration in the module, so a package outside Std or Ark gets W3006 unless its `pudu.toml` sets `[unstable] features = ["mobile"]` (or `"ark"`). Uses inside Std or inside Ark are same-package and exempt. No Ark module imports Std.Mobile, so the shipped library raises no W3006 on itself. The Ark fixtures accept the feature through `test-fixtures/ark/pudu.toml` because the Ark gates lint them. The benchmark gates lint `bench/GroundBench.pudu` and `bench/MotionBench.pudu` the same way, so `bench/pudu.toml` sets `[unstable] features = ["ark", "mobile"]`; it adds no search roots.
- Phase 5b, pending: implementation `since` at method resolution and at bound discharge (`src/Pudu/Type/Check/Bound.hs`).
- Phase 9, done for export-level rules: `pudu api check --baseline <index.json> <files>` ([[Cli Api]], [[Lifecycle Compat]]) classifies added, removed, signature, newly deprecated, stabilized and since changes, and refuses a rewritten `since` with E3112 ([[Lifecycle Constants]]). Pending rule rows: member add, remove and reorder; trait members with and without defaults; impl add and remove; const value and const type; derive-read attribute changes (encoding-visible, requires `--accept encoding`); the ledger window for removals. The repo-root `api-lifecycle.json` and `scripts/api-lifecycle.py` remain until `pudu api check` replaces the CI step.

## B. What exists today, and what is missing

### Already present

| Capability | Evidence |
|---|---|
| Attribute syntax `@name` / `@name(literal, …)`, placed before `export` | `wiki/grammar/pudu.md:45-47`; parser `src/Pudu/Frontend/Parser/Declaration.hs:108-142` |
| Attributes must be declared (`export attribute name(Str, …)`); kinds Str/Int/Float/Decimal/Bool/Char | `src/Pudu/Frontend/Syntax/Tree.hs:139-157`; `wiki/grammar/pudu.md:333` |
| Unknown attribute E3104 (nearest-name help), arity/kind E3105, conflicting declarations E3106, unsupported kind E1069 | `src/Pudu/Type/Check/Attribute.hs:85-97`; `wiki/handoffs/2026-11-18-declared-attributes.md` |
| Declarations are program-wide, keyed by bare name, travel in interfaces | `src/Pudu/Type/Env.hs:185-187`; `src/Pudu/Type/Interface.hs:93-96` |
| A library-declared attribute with compiler meaning (`@static_function`, E3103) | `lib/Std/Mobile/Memo.pudu:7,15`; `src/Pudu/Type/Formation.hs:58`; `src/Pudu/Type/Check/Static.hs` |
| Attribute declarations documented (`DocAttribute`) | `src/Pudu/Doc.hs:70-73,225` |
| Machine-readable export index `pudu api --json` → `{"version","exports":[{module,name}]}` | `app/Main.hs:480,1439-1465` |
| Scheduled-removal policy file + CI check (schema 1, `deprecatedIn`, one-release window, Std-only) | `api-lifecycle.json`; `scripts/api-lifecycle.py`; `.github/workflows/ci.yml:168`; commit `fdbf0b800` (#193) |
| Ark is explicitly waiting on this: "Stable API designation requires extending the current Std-only API lifecycle policy to Ark." | `wiki/architecture/ARK.md:13` |
| Manifest `package.language` requirement, validated (E2090) | `src/Pudu/Compiler/Manifest.hs:96,396,468-478` |
| Semantic version + requirement parsing (`parseVersion`, `parseRequirement`, `satisfies`, `Bound`) | `src/Pudu/Package/Version.hs` |
| Std/Ark versioned with the compiler (`versionText`) | `src/Pudu/Version.hs:20`; `wiki/architecture/PACKAGES.md:485` |
| Severities Error/Warning/Note; codes `E|W` + group 0–7 + 3 digits | `src/Pudu/Diagnostic.hs:35,56-64,135-141` |
| Warning allow-lists: `[lint] allow`, `// pudu-lint: allow-file / allow-next`, `pudu lint --allow`; closed `knownWarningCodes` | `src/Pudu/Lint/Config.hs:60-120,161-163`; `src/Pudu/Cli/Lint.hs:138` |
| `pudu lint` fails on any unallowed warning (a deny mode), has `--fix` | `src/Pudu/Cli/Lint.hs:136-137,360` |
| Doc index with kinds, signatures and JSON shape; `pudu doc --json/--html` | `src/Pudu/Doc.hs:54-98`; `src/Pudu/Doc/Json.hs`; `app/Main.hs:481-483` |
| LSP hover, completion, code actions (format, implement members) | `src/Pudu/Lsp/Hover.hs`, `Completion.hs`, `CodeAction.hs` |
| Missing-name diagnostics where a removal note can attach: E2010 unresolved value, E2013 not exported (import list), E3033 missing member plus `missingMemberHelp` | `src/Pudu/Semantic/Resolve/Context.hs:361`; `src/Pudu/Semantic/Interface.hs:204-209`; `src/Pudu/Type/Check/Rule.hs:352-366`; `wiki/grammar/pudu.md:208` |
| Release tags v0.1.0 (2026-09-15) … v0.1.3 (2026-10-05), each shipping `pudu api --json` | `git tag`; `app/Main.hs` at each tag |

### Missing

- **Attributes on anything except types, fields and variants.** Functions, consts, traits, trait members, impls, macros, foreign declarations and the module header are rejected with E1064 (`src/Pudu/Frontend/Parser/Declaration.hs:144-159`). This is the main grammar or admission change the feature needs.
- **Owner identity for attribute declarations.** `declaredAttributes :: Map Text [AttributeParameter]` (`src/Pudu/Type/Env.hs:187`) records no declaring module.
- **Deprecation, since and stability markers in source.** A sweep of `lib/` for "deprecat", "since", "unstable" and "experimental" finds nothing used as a marker.
- **Use-site lifecycle checks, lifecycle fields in the doc and API JSON, and LSP surfacing.**
- **Signatures in `pudu api --json`.** It emits names only, so compatibility diffing has nothing to compare. The signature data does exist in the doc index `shape` (`src/Pudu/Doc/Json.hs`).
- **Removal ledger in the distribution.** `api-lifecycle.json` sits at the repo root, is only read by a Python script, and holds only Std removals.

## C. Input proposal mapping

The input proposal named its lifecycle forms as attribute markers with arguments. This section maps each form to Pudu and records what was kept, changed or dropped.

### Input proposal mapping

| Input proposal form | Pudu form | Note |
|---|---|---|
| The input proposal's `#[since]` | `@since("0.1.0")` | Declared `export attribute since(Str)` |
| The input proposal's `#[stable]` | *(no attribute)* | Stable is the default for an exported declaration without `@unstable`, so stable plus unstable cannot be written |
| The input proposal's `#[unstable]` | `@unstable("feature")` | The feature name is required. A bare unstable mark gives nothing to opt into |
| The input proposal's `#[unstable]` with `feature` and `issue` arguments | `@unstable("x")` | Dropped `issue`. Each feature name maps to its tracking issue once, in the feature table in the wiki, rather than on every declaration |
| The input proposal's `#[deprecated]` with `since`, `note` and `replacement` arguments | `@deprecated("0.2.0", "note")` plus an optional `@use_instead("Std.Text.upper")` | Positional; the replacement is separate because it is optional, and it is a checked path rather than free text |
| The input proposal's `#[stable_since]` | `@stabilized("0.2.0")` | Replaces `@unstable(...)` when a feature stabilizes |
| The input proposal's `#[removed]` | *(no attribute)*: an entry in the `lifecycle.json` ledger | A removed API has no declaration to attach to |
| The input proposal's `pub fn` | `export fn` | |
| Several attribute markers per declaration | Several `@…` lines before `export` | Already supported (`src/Pudu/Frontend/Parser/Declaration.hs:110-116`) |
| The input proposal's `--target-version` flag | Lower bound of `package.language` | See the Choices below |
| The input proposal's `--deny` and `--allow` flags | `pudu lint` (deny) / `[lint] allow = ["W3005"]`, `pudu lint --allow W3005`, `// pudu-lint: allow-next W3005` | Existing mechanisms |
| The input proposal's `compiler api export --format json` | `pudu api --json` (schema 2) | Extends the existing command |
| The input proposal's `compiler api check --baseline-version` | `pudu api check --baseline <index.json>` | |

### Choices

#### Keep

| Input proposal item | Reason |
|---|---|
| `since` as immutable history, kept separate from stability | Correct. It prevents a stabilization from rewriting availability |
| A separate stabilization version | Needed so that "available in 0.1.4" and "guaranteed from 0.2.0" are both true. Kept as `@stabilized` |
| Deprecation is a warning that never rewrites code silently | Matches `pudu fmt`, which only re-lays out code. A replacement is offered as an explicit LSP or `pudu lint --fix` action |
| Compiler version distinct from target version | Kept. It is already distinct: `versionText` versus `package.language` |
| Versioned machine-readable export | Kept, through the existing command |
| Compatibility checking needs signature diffing, not attributes alone | Correct, and the most valuable phase. Section D.10 makes it concrete for Pudu's type system |
| The test matrix | Kept, mapped to Pudu fixture conventions in section F |

#### Change

| Input proposal item | Change | Reason |
|---|---|---|
| Bracketed attribute syntax and named arguments | Pudu `@name(...)`, positional, declared | A parallel attribute mechanism would bypass #965. Declaring the lifecycle attributes makes misspellings (`@sinse`) E3104 with a suggestion, at no extra cost |
| A stable marker plus an unstable marker, with a "reject both" rule | Stable is the default; only `@unstable(feature)` exists | It makes the invalid state impossible to write instead of validating it after the fact |
| A stability enum argument (worth considering) | Not possible today: attribute parameters are literal kinds only (`src/Pudu/Frontend/Syntax/Tree.hs:150-157`) | Adding enum-typed attribute parameters is a larger change to #965. Making stable the default gets the same benefit for free. Tracked as #1085 |
| Independent standard library version line | `since` in Std and Ark is the compiler version | `wiki/architecture/PACKAGES.md:485`: "the standard library is versioned with the compiler". Two version lines for one artifact would invent a mapping nobody maintains |
| Version namespace "Std only" | Each package's own `[package] version` | The same rules apply to every package. `scripts/api-lifecycle.py` is Std-only today, and `wiki/architecture/ARK.md:13` already asks for more than that |
| `--target-version` CLI flag | Lower bound of `package.language` (and of each dependency requirement) | The manifest already states which versions the code claims to support, and availability checking is exactly the enforcement of that claim. A flag would be a second source of truth. One-off checks can edit the manifest |
| Error and warning codes numbered E1001–E1010 / W1001–W1004 | E3107–E3114, W3005–W3007 | E1001 is a live parse code ("expected …", `src/Pudu/Frontend/Parser/State.hs:345`). Group 1 is parsing, 2 resolution and the manifest, 3 checking. Attribute codes already live at E3104–E3106. E3107–E3115 and W3005–W3008 have zero uses in src, app, wiki or test (checked) |
| `--deny` / `--allow` flags | Existing `[lint] allow`, allow directives, `pudu lint` | These mechanisms already exist and are tested. Only `knownWarningCodes` needs the new codes (`src/Pudu/Lint/Config.hs:161-163`) |
| "Not later than the containing release" | A `since` greater than the owning package's version means **unreleased**. That is allowed; `pudu release <v>` refuses while any `since` exceeds `<v>`, and `pudu api check` refuses a `since` the baseline contradicts | Dev already contains work past 0.1.3 under version 0.1.3, and the next version number is not known until release |
| Required `since` as a compiler error | A lint warning (W3007) from `pudu lint`, which fails on warnings. Std and Ark CI runs it; packages opt in with `[api] since = "required"` | A hard error would break every existing package on upgrade |
| Inheritance "lifecycle attributes on modules/types apply to members" | Kept, with module-header attributes added (lifecycle only) and exact rules in D.5 | The input proposal left "no exception mechanism" and override legality vague |

#### Drop

| Input proposal item | Reason |
|---|---|
| The stable marker | Redundant (see Change above) |
| The removed marker and tombstone declarations | A tombstone is dead source that a reader must skip and that the "no dead code" rule forbids. The ledger is data and is read only when a name fails to resolve |
| `issue = …` on every declaration | It belongs in the feature table, once per feature |
| W1003 "approaching scheduled removal" | There is no removal date in source. Removal is a release decision recorded in the ledger. The existing one-release window becomes a ledger and CI policy (D.9) |
| W1004 "metadata inconsistency" as a compiler warning | Inconsistency between source and history can only be seen with a baseline, so it is a `pudu api check` finding |
| "Add optional parameter: potentially non-breaking" | Too vague. In Pudu it changes the function's value type, so D.10 classifies it precisely |

### Points the input proposal left open

- **Impls.** They are not named at a use site, so an unstable or deprecated impl cannot be checked cheaply. Only `@since` is allowed on an impl. It is checked when method resolution or bound discharge selects that impl.
- **Trait members.** A member with `since` greater than the target is fine for callers if it has a default. For implementers, a required member added later is a compatibility break, not an availability question, so it is handled in D.10.
- **Fields and variants.** `since` is honoured at construction, field access and pattern sites. Adding a field or variant is still breaking for exported records and sums (D.10).
- **Type aliases.** They are transparent (`wiki/grammar/pudu.md:138`), so a use is checked against the alias declaration's own lifecycle and then against the target type's.
- **Re-exports.** Pudu has none: imports only (`wiki/grammar/pudu.md:40-44`). Nothing to specify.
- **Generic instantiation.** The type arguments are named, and each name is checked where it appears. Bound discharge selecting a `@since` impl is checked in phase 5b.
- **Performance.** Sparse per-module tables, filtered once per target. See D.6, and the measurement requirement in section F.

## D. Proposed design (normative)

### D.1 Surface syntax

The attributes are declared in `lib/Std/Lifecycle.pudu`:

```pudu
module Std.Lifecycle

/// The first release of the owning package that exports this declaration.
/// Written once and never changed.
export attribute since(Str)

/// Exported but outside the compatibility promise, behind the named feature.
export attribute unstable(Str)

/// The release from which a formerly unstable declaration is stable.
export attribute stabilized(Str)

/// The release that deprecated this declaration, and why.
export attribute deprecated(Str, Str)

/// The exported path that replaces a deprecated declaration.
export attribute use_instead(Str)
```

Examples on real Std declarations (`lib/Std/Path.pudu:70,98`, `lib/Std/Json.pudu:81`, `lib/Std/Mobile/View.pudu:1`, `lib/Std/Mobile/Memo.pudu:15`).

A function is introduced in release 0.1.0:

```pudu
@since("0.1.0")
export fn join(left: Str, right: Str) -> Str { ... }
```

In release 0.2.0 the same declaration is deprecated. Its `since` does not change; the deprecation and its replacement are added:

```pudu
@since("0.1.0")
@deprecated("0.2.0", "joining two parts is joinAll with two parts")
@use_instead("Std.Path.joinAll")
export fn join(left: Str, right: Str) -> Str { ... }
```

Another function, introduced in release 0.1.0 and never changed:

```pudu
@since("0.1.0")
export fn decode(source: Str) -> Result[Json, JsonError] { ... }
```

A whole unstable module puts the attributes before the module header:

```pudu
@since("0.1.4")
@unstable("mobile")
module Std.Mobile.View
```

An attribute with compiler meaning sits beside lifecycle attributes:

```pudu
@since("0.1.4")
@static_function
export type Render[K] = | Render(Build[K])
```

A stabilized declaration keeps its original `since`:

```pudu
@since("0.1.4")
@stabilized("0.2.0")
export type View
```

A record field added in a later release:

```pudu
export type Shown = {
  id: UInt32,
  view: View,
  @since("0.2.0") children: Array[Shown],
}
```

Grammar changes in `wiki/grammar/pudu.md`:

```ebnf
program        = attribute*, module_decl, import_decl*, top_declaration* , EOF ;
trait_member   = attribute*, "async"?, "fn", ... ;
impl_decl      = "impl", ..., "{", (attribute*, function_decl)*, "}" ;
```

`top_declaration` already admits `attribute*` before any declaration kind. Today the admission check rejects attributes on non-types (E1064). Under this design, that restriction moves from the parser to the checker and becomes target-aware (D.2).

### D.2 Attribute schemas and admission

- **Owner identity.** `declaredAttributes` becomes `Map Text DeclaredAttribute { parameters, owner :: ModuleName }`. A lifecycle attribute is one whose owner is `Std.Lifecycle`. Another module declaring `since`, even with the same parameters, gets E3106 ("since is declared by Std.Lifecycle"). This reserves the five names without making them keywords.
- **Always loaded.** `Std.Lifecycle`'s interface is installed with the prelude, so neither Std nor third-party packages import it. It declares only attributes, so this costs nothing.
- **Targets.** A const table keyed by attribute kind decides where an attribute may appear (no if-ladder):

| Attribute | Module header | fn / const / type / trait / macro / foreign | trait member / impl method | field / variant | impl | attribute decl |
|---|---|---|---|---|---|---|
| `@since` | yes | yes | yes | yes | yes | yes |
| `@unstable`, `@stabilized`, `@deprecated`, `@use_instead` | yes | yes | yes | yes | no | yes |
| Any other declared attribute | no | type only | no | yes | no | no |

  A violation keeps code **E1064** with the same meaning ("attribute not admitted here"). The help text names the targets the attribute does allow.

- **Private declarations.** A lifecycle attribute on a non-exported declaration (not reachable from outside the package) is **E3110**, with the help "lifecycle describes exported API; remove it or export the declaration".

### D.3 Lifecycle value and states

```text
Lifecycle = { since :: Maybe Version
            , stability :: Stable | Unstable Feature | Stabilized Version
            , deprecation :: Maybe (Version, Note, Maybe Path) }
```

`Version` is `Pudu.Package.Version.Version`, parsed with `parseVersion` (`src/Pudu/Package/Version.hs`).

| State | Written as | Compatibility promise | Use-site effect |
|---|---|---|---|
| Stable | no `@unstable` | yes, from `since` | none |
| Unstable | `@unstable("f")` | no | W3006 unless `f` is opted in |
| Stabilized | `@stabilized("v")` | yes, from `v` | none (availability still uses `since`) |
| Deprecated (orthogonal) | `@deprecated("v", "note")` | unchanged | W3005 |
| Removed | ledger entry | n/a | E3114 when the name fails to resolve |

Allowed transitions between releases, enforced by `pudu api check`:

| From | To |
|---|---|
| absent | Stable or Unstable (adds `since`) |
| Unstable | Stabilized, Deprecated, or Removed, with no deprecation needed |
| Stable / Stabilized | Deprecated |
| Deprecated | Removed, after at least the window in D.9 |
| any | `since` changes: **refused** |

### D.4 Declaration rules (formation, E3107–E3112)

| Code | Rule | Message (example) |
|---|---|---|
| E3107 | Every version argument parses as a release version | `@since expects a release version like "0.1.4"`; help: `write MAJOR.MINOR.PATCH` |
| E3108 | Order: `deprecated ≥ since`; `stabilized > since`; a child's `since ≥` its parent's `since` | `deprecated in 0.1.2 before its since 0.1.4` |
| E3109 | Conflict: `@unstable` with `@stabilized`; a lifecycle attribute twice; `@use_instead` without `@deprecated`; `@stabilized` under an `@unstable` parent | `@stabilized contradicts @unstable("mobile") on the same declaration` |
| E3110 | Lifecycle attribute on a private declaration, or a non-`since` lifecycle attribute on an impl | (D.2) |
| E3111 | `@use_instead` must name an exported declaration of a loaded module that is not itself deprecated or unstable, and is not the declaration itself | `@use_instead("Std.Path.joinAl") names nothing Std.Path exports`; help: nearest name |
| E3112 | A `since` contradicting the baseline (raised only by `pudu api check`) | `@since("0.1.2") but 0.1.2 did not export Std.Path.joinAll` |

### D.5 Inheritance

The effective lifecycle of a member is computed in one top-down fold: module header, then declaration, then member (field, variant, trait member, impl method).

- **`since`.** A member without its own `since` inherits it. If it has one, it must be ≥ the parent's (E3108).
- **`unstable`.** It is inherited. A member cannot be more stable than its parent: `@stabilized` under an unstable parent is E3109. The way out is to stabilize the parent. A child may name a different feature; a use then needs both opted in.
- **`deprecated`.** It is inherited. A member's own deprecation may be earlier, never later. The effective value is the earliest, with the nearest note.
- **`use_instead`.** It is not inherited, because a replacement for a type is not a replacement for each of its fields.
- **Removal.** It is not inherited; the ledger lists each removed name.
- **Impls.** An impl's effective `since` is max(impl, trait, type).
- **Required `since`.** W3007 asks for an explicit `since` on exported top-level declarations only. Members may inherit.

### D.6 Availability and deprecation checking

**Phase placement.** Collection runs in formation, in the same pass that builds `declaredAttributes` (`src/Pudu/Type/Formation.hs`). Checks run in the type checker at name-resolution points. A module's effective lifecycle map is stored in its interface (`src/Pudu/Type/Interface.hs`). That changes the stored-interface shape, so the interface cache must be invalidated. Verify that the cache key covers the compiler digest (`src/Pudu/Version/Digest.hs`, `src/Pudu/Cache/Persist.hs`); if it does not, bump its format tag.

**Data.**

- `LifecycleKey = Top Namespace Text | Member NominalId Text | Impl NominalId NominalId`
- Per imported module: `Map LifecycleKey Lifecycle`. It is sparse, holding only declarations that have attributes.
- Per compilation: `target :: Map PackageId (Maybe Version)`. Std and Ark come from `package.language`'s lower bound. Each dependency comes from its requirement's lower bound (`parseRequirement`; `Bound`). `Nothing` means no availability check.
- `optIn :: Set Feature` comes from `[unstable] features`.
- At interface install, each imported module's map is filtered once to the entries that matter for this target: `since > target`, deprecated, or unstable with a feature not in `optIn`. This is the **active table**. For an up-to-date project the table is expected to be empty for almost every module, so the hot check is `Map.null`.

**Hook points.** Each is one lookup when the owning module's active table is non-empty:

1. Import items `import M { a }` (`src/Pudu/Semantic/Interface.hs`, import bindings)
2. Qualified values and types `M.a` (`src/Pudu/Type/Check/Qualified.hs`, `lookupName` users)
3. Method and trait-member resolution (`src/Pudu/Type/Check/Method.hs`)
4. Type names in signatures and annotations (`src/Pudu/Type/Formation.hs`)
5. Record construction, field access, record and variant patterns (`src/Pudu/Type/Check/Record.hs`, `Pattern.hs`)
6. Bound discharge selecting an `@since` impl (`src/Pudu/Type/Check/Bound.hs`). This is phase 5b.

If the checker already records one use-to-declaration map (for the LSP's definition and references), a single post-pass over it would replace hooks 1–5. **Verify this before choosing.**

**Rules at a use site.**

- **Exemption.** Uses inside the declaring package are exempt from all three checks. Uses inside a declaration that is itself deprecated, or unstable under the same feature, are exempt from W3005 and W3006.
- **E3113** when `since > target(owner)`.
- **W3006** when unstable and the feature is not opted in.
- **W3005** when deprecated.
- **Order.** At most one diagnostic per use site, in that order.

**Removed names (E3114).** When resolution already fails (E2010, E2013, E3033), the ledger is consulted, and only then. On a hit the diagnostic becomes E3114. The ledger file is read lazily, once per compilation, on the first failure. Success paths never touch it.

### D.7 Diagnostics

All are new codes in the existing families. Wording follows the existing style: lower-case message, help states the action.

```text
error[E3113]: Std.Path.joinAll is not available in 0.1.2
  --> src/Report.pudu:14:9
   |
14 |   let p = Path.joinAll(&parts)
   |           ^^^^^^^^^^^^
   = note: Std.Path.joinAll is exported since 0.1.4; package.language allows ">=0.1.2 <0.2.0"
   = help: raise package.language to ">=0.1.4", or avoid Std.Path.joinAll

warning[W3005]: Std.Path.join is deprecated since 0.2.0
  --> src/Report.pudu:9:11
   = note: joining two parts is joinAll with two parts
   = help: use Std.Path.joinAll

warning[W3006]: Std.Mobile.View.View is unstable (feature "mobile")
   = help: add "mobile" to [unstable] features in pudu.toml to accept changes to it

error[E3114]: Std.Path.join was removed in 0.3.0
   = note: deprecated since 0.2.0: joining two parts is joinAll with two parts
   = help: use Std.Path.joinAll
```

| Code | Severity | Phase | Meaning |
|---|---|---|---|
| E1064 | error | check (moved) | Attribute not admitted on this target (existing code, now target-aware) |
| E3106 | error | formation | A lifecycle name declared outside `Std.Lifecycle` (existing code, extended) |
| E3107 | error | formation | Invalid lifecycle version |
| E3108 | error | formation | Lifecycle versions out of order (including inheritance) |
| E3109 | error | formation | Conflicting or duplicate lifecycle attributes |
| E3110 | error | formation | Lifecycle on a private declaration / impl misuse |
| E3111 | error | formation | Invalid `@use_instead` target |
| E3112 | error | `pudu api check` | `since` contradicts the baseline |
| E3113 | error | check | Not available in the target version |
| E3114 | error | resolution failure | Removed API (ledger) |
| W3005 | warning | check | Deprecated use |
| W3006 | warning | check | Unstable use without opt-in |
| W3007 | warning | `pudu lint` | Exported declaration without `@since` (when required) |
| E2090 | error | manifest | Malformed `[unstable]` / `[api]` keys (existing manifest code) |

All named codes are added as constants in `src/Pudu/Lifecycle/Constants.hs`. W3005–W3007 are also added to `knownWarningCodes` and to `compilerRule`, as `deprecated-use`, `unstable-use` and `missing-since` (`src/Pudu/Cli/Lint.hs:277-287`). The LSP marks W3005 diagnostics with the protocol's "deprecated" tag (strikethrough).

### D.8 Manifest and CLI

```toml
[package]
version = "0.3.0"
language = ">=0.1.4 <0.2.0"   # lower bound = Std/Ark target

[dependencies]
"@alice/json-schema" = "^1.4"  # lower bound 1.4.0 = target for its @since

[unstable]
features = ["mobile"]          # accepted unstable features

[api]
since = "required"             # turns on W3007 for this package (default "optional")
```

Unknown keys are E2090. A feature name no loaded module declares is a `pudu lint` note, not an error, so a stabilized feature left in the list does not break builds. `pudu release` refuses to publish while any `since` is greater than the release version, and lists accepted unstable features in the release notes.

| Command | Purpose |
|---|---|
| `pudu check` / `run` / `build` / `test` | Availability, deprecation and unstable checks (warnings do not fail) |
| `pudu lint [--allow CODE]` | Same, failing on warnings (deny mode); W3007 |
| `pudu lint --fix` | Applies `@use_instead` replacements only when the replacement is a plain path substitution (explicit request; `pudu fmt` never does) |
| `pudu api --json <files>` | Schema-2 metadata export (D.9); implemented by [[Cli Api]] |
| `pudu api check --baseline <index.json> <files>` | Compatibility verdict (D.10) |
| `pudu api removed <Module> <name> --in <version>` | Appends a ledger entry, replacing `api-lifecycle.py schedule` |

### D.9 Metadata export and removal ledger

**`pudu api --json`, schema 2.** It keeps `version`, `exports[].module` and `exports[].name` so that `scripts/api-lifecycle.py` keeps working during the transition.

```json
{
  "schema": 2,
  "package": "std",
  "version": "0.2.0",
  "exports": [
    {
      "module": "Std.Path",
      "name": "join",
      "kind": "function",
      "signature": "fn join(left: Str, right: Str) -> Str",
      "shape": { "...": "the doc index structure from Pudu.Doc.Json" },
      "since": "0.1.0",
      "stability": { "state": "stable" },
      "deprecated": { "since": "0.2.0", "note": "…", "useInstead": "Std.Path.joinAll" },
      "members": [
        { "name": "children", "kind": "field", "since": "0.2.0", "...": "…" }
      ],
      "attributes": [ { "name": "json", "arguments": ["id"] } ]
    }
  ]
}
```

- `stability.state` is one of `"stable"`, `"unstable"` (with `"feature"`) or `"stabilized"` (with `"since"`).
- `members` covers fields, variants (in declaration order, with index), trait members with a `hasDefault` flag, and impl methods.
- `attributes` lists the declared attributes a derive reads, because changing one changes encodings.

**`lib/lifecycle.json`, schema 2.** It is moved from the repo root `api-lifecycle.json` and ships with the compiler. Third-party packages keep a `lifecycle.json` beside `pudu.toml`.

```json
{
  "schema": 2,
  "removed": [
    {
      "module": "Std.Path",
      "name": "join",
      "kind": "function",
      "since": "0.1.0",
      "deprecated": "0.2.0",
      "removed": "0.3.0",
      "note": "…",
      "useInstead": "Std.Path.joinAll"
    }
  ]
}
```

**Window policy.** This is the existing rule from `scripts/api-lifecycle.py`, generalized. A stable declaration may be removed only in a release later than its `deprecated` version, and only with a ledger entry. Unstable declarations may be removed without either step, but still get a ledger entry so E3114 can explain the removal.

### D.10 Compatibility checker (`pudu api check`)

It diffs two schema-2 exports by `(module, name, kind)`. Unstable declarations are skipped. Each finding is classified as **breaking**, **minor** or **patch**. The verdict is the highest finding, and the release requires a matching bump under the caret rule in `wiki/architecture/PACKAGES.md`.

| Change | Class | Why in Pudu |
|---|---|---|
| Add export / member with `since` = new version | minor | |
| Remove or rename export (stable, no ledger entry or window unmet) | breaking | |
| Change a `since` | E3112 | History is immutable |
| fn: add a parameter without default; change a parameter or return type; add a type parameter or bound | breaking | |
| fn: remove a bound; widen `Result` error to a superset sum | breaking for function values | A function used as a value has a fixed type |
| fn: add a parameter **with** default | minor, flagged | Calls compile, but the function's value type changes |
| Change a default value | patch, flagged as behaviour | |
| Record: add / remove / retype a field | breaking | Construction names every field |
| Record: reorder fields | encoding-visible | `Std.Meta.fields` walks declaration order, so derived Json/Binary output changes |
| Sum: add a variant | breaking | Exhaustive `match` (`src/Pudu/Type/Exhaust.hs`) |
| Sum: remove a variant or change its payload | breaking | |
| Sum: reorder variants | encoding-visible | `Variant.index` changes (`lib/Std/Meta.pudu:17`) |
| Trait: add a member without default | breaking | Implementers |
| Trait: add a member with default | minor, flagged | Possible name collision with inherent methods |
| Trait: remove a member or change a signature | breaking | |
| Impl removed | breaking | Bounds stop holding |
| Impl added | minor | |
| const: change type | breaking | |
| const: change value | patch, flagged | Values fold into dependents at compile time |
| Change a derive-read attribute (`@json("id")`, `@binary`, `@column`, `@skip`) | encoding-visible | Wire format |
| Deprecate | minor | |
| Stabilize | minor | |

"Encoding-visible" findings fail the check unless the change is acknowledged with `--accept encoding`. They are not automatically breaking, because the types still line up.

### D.11 Documentation and LSP

- **Doc index.** `DocEntry` gains `docLifecycle :: Lifecycle`, the effective value after inheritance (`src/Pudu/Doc.hs:91-98`). `pudu doc --json` emits the same `since`, `stability` and `deprecated` objects. `pudu doc --html` (`src/Pudu/Doc/Site.hs`) shows badges ("since 0.1.4", "unstable: mobile", "deprecated in 0.2.0 → Std.Path.joinAll"). Search (`src/Pudu/Doc/Search.hs`) gets `stability:` and `since:` filters. Historical docs are the docs generated at each tag; lifecycle fields appear only in the tags that carry them.
- **Hover.** One lifecycle line under the signature (`src/Pudu/Lsp/Hover.hs`).
- **Completion.** Deprecated items carry the protocol's deprecated tag and sort last. Unstable items show their feature, and items not available for the target are hidden (`src/Pudu/Lsp/Completion.hs`).
- **Code action.** "Replace with Std.Path.joinAll" on W3005 when `@use_instead` is a plain path substitution (`src/Pudu/Lsp/CodeAction.hs`). It is never applied automatically.

## E. Migration plan for existing Std and Ark

**Inventory.** There are 5808 `^export` lines under `lib/`: 563 in `Ark/` and 428 in `Std/Mobile/` (counted).

1. **Ground truth from tags.** For each tag v0.1.0–v0.1.3, download that release's binary and run its own `pudu api --json` (present at every tag) and `pudu doc --json` over that tag's `lib/`. Each export's `since` is the first tag whose index lists it. Members (fields, variants, methods) come from `doc --json` where that tag emits them. A member absent from its type's first tag gets its own later `since`.
2. **Unreleased.** Everything on dev that is absent from v0.1.3 gets `@since("0.1.4")`, or whatever the next release is named (decision 1 in section G). Nothing is guessed: no tag, no earlier `since`.
3. **Writer.** `scripts/lifecycle-backfill.py` inserts `@since` lines before `export` and runs `pudu fmt`. It is idempotent and refuses to overwrite an existing `@since`. Its output is reviewed as one commit per top-level module group. The script uses the same `package_info.load_package` path as `scripts/api-lifecycle.py`.
4. **Module headers instead of per-declaration attributes** where every export shares a version:
   - `@unstable("mobile")` on every `Std.Mobile.*` module
   - `@unstable("ark")` on `Ark.*` (`wiki/architecture/ARK.md:13`)
   - candidates for `@unstable("native-ui")` or similar are any module whose wiki page says it is not yet release-ready (`wiki/architecture/RELEASE-READINESS.md`), with the owner deciding per module
5. **Ledger.** `api-lifecycle.json` (`{"schema":1,"removals":[]}`, currently empty) moves to `lib/lifecycle.json` as schema 2. `scripts/api-lifecycle.py check` becomes `pudu api check` in CI (`.github/workflows/ci.yml:168`), and the script is deleted in the same PR.
6. **Gate.** Once the backfill lands, `pudu lint` over `lib/` with W3007 denied joins the CI gates (`test/gates.sh`), so a new export without `@since` cannot merge.

## F. Implementation plan

Rules that apply to every phase:

- The wiki mirror page with a resolved Grill Log comes before code.
- Diagnostic codes go in `src/Pudu/Lifecycle/Constants.hs`.
- Attribute-kind and target dispatch goes through const tables.
- New files stay under 500 lines. `app/Main.hs` (1480 lines) and `src/Pudu/Frontend/Syntax/Tree.hs` (>680 lines) only gain dispatch lines and fields.
- Fixtures go under `test-fixtures/lifecycle/` with a spec in `test/Pudu/Compiler/Program/LifecycleSpec.hs`.

| # | Phase | Files | Tests (success / failure / regression / diagnostic) | Size | Risk |
|---|---|---|---|---|---|
| 0 | Design record | `wiki/architecture/API-LIFECYCLE.md`, `wiki/decisions/ADR-0032-api-lifecycle.md`, `wiki/grammar/pudu.md`, handoff | — | S | Owner answers section G |
| 1 | Attribute admission on all targets plus module-header attributes; owner identity | `Frontend/Parser/Declaration.hs` (`admitAttributes`), `Frontend/Parser/Declaration/Type.hs`, the trait/impl parsers, `Syntax/Tree.hs` (attribute fields on fn/const/trait/member/impl/module), `Type/Env.hs` (`DeclaredAttribute`), `Type/Check/Attribute.hs` (target table; under 300 lines) | `@json` on a fn still E1064 with new help; `@skip` on a field unchanged; module-header parse; regression on every existing `test-fixtures/attributes/*` | M | Stored-interface shape changes, so check cache invalidation. `Tree.hs` is already large; add fields only |
| 2 | `Std.Lifecycle` declarations plus collection and validation (E3107–E3111) | `lib/Std/Lifecycle.pudu`, `src/Pudu/Lifecycle/Value.hs`, `Lifecycle/Constants.hs`, `Lifecycle/Collect.hs` (inheritance fold), hook in `Type/Formation.hs`, interface field in `Type/Interface.hs` | One fixture per code; inheritance success cases; user-declared `attribute since(Str)` gives E3106 | M | Prelude install of `Std.Lifecycle` must not perturb E3104's "did you mean" ordering |
| 3 | Deprecation and unstable use (W3005, W3006), `[unstable]` manifest | `Lifecycle/Use.hs` (active-table filter + check), hooks in `Type/Check/Qualified.hs`, `Method.hs`, `Record.hs`, `Pattern.hs`, `Semantic/Interface.hs`; `Compiler/Manifest.hs`; `Lint/Config.hs`, `Cli/Lint.hs` | Warning at each hook kind; exemption inside the owning package; `allow-next` suppression; feature opt-in silences | M | Hook coverage. Prefer the post-pass if a use-to-declaration map exists |
| 4 | Target version (E3113) | `Lifecycle/Target.hs` (requirement lower bounds via `Package/Version.hs`), `Compiler/Manifest.hs` | `language = ">=0.1.2"` plus a 0.1.4 API gives E3113; no `language` means no check; dependency requirement bound | S | Single-file programs (no manifest) skip silently; document this |
| 5 | Removal ledger (E3114) + `pudu api removed` | `Lifecycle/Ledger.hs`, failure-path hooks at E2010/E2013/E3033 sites, `lib/lifecycle.json`, `Cli/Api.hs` | Removed name gives E3114 with help; an unknown name still gives E2010; ledger is never read on success (assert with a missing ledger file) | S | — |
| 5b | Impl `since` at method resolution and bound discharge | `Type/Check/Method.hs`, `Type/Check/Bound.hs` | Impl added in 0.1.4 used with target 0.1.2 | S | Bound-discharge paths are spread out |
| 6 | Schema-2 `pudu api --json` | `src/Pudu/Cli/Api.hs` (moved out of `app/Main.hs:1439-1465`), reuse `Doc/Json.hs` | Golden JSON; `scripts/api-lifecycle.py` still passes on schema-2 output | S | Consumers of the existing output |
| 7 | Docs + LSP | `Doc.hs`, `Doc/Json.hs`, `Doc/Site.hs`, `Doc/Search.hs`, `Lsp/Hover.hs`, `Lsp/Completion.hs`, `Lsp/CodeAction.hs`, `Lsp/Diagnostics.hs` | `test-fixtures/lsphover`, `lspcompletion` cases; doc JSON golden | M | — |
| 8 | Std/Ark backfill + CI gate | `scripts/lifecycle-backfill.py`, `lib/**`, `.github/workflows/ci.yml`, `test/gates.sh` | Every export has an effective `since`; W3007 is clean | L (mechanical) | A large diff. Reviewing it per module group keeps it whole-feature but readable |
| 9 | `pudu api check` | `src/Pudu/Lifecycle/Compat.hs`, `Lifecycle/Compat/Rules.hs` (rule table), `Cli/Api.hs` | One fixture pair per table row in D.10; E3112 | L | Signature equality modulo alias transparency and type-parameter renaming |

**Performance requirement (measurement owed).** Phases 2–4 record `pudu check` timings over all of `lib/` and over the bench workloads at -O2, from a cleared optimization directory, before and after the change. The design expects one formation pass over attributes plus one `Map.null` per use site. That expectation is not measured yet, and this page records no timing. The measurements are attached to the phase's wiki page when they are taken.

## G. Decisions for the owner

Each question below has a recommended answer. The owner confirms or overrides each before the phase it blocks.

1. **Name of the next release for backfilled and unreleased APIs.** Recommend `0.1.4` if the next tag is a patch, otherwise `0.2.0`. Decide before phase 8, because history cannot be changed afterwards. Recorded: `0.1.4`, the recommended answer, on the basis that the next tag is a patch (see [[scripts/lifecycle-backfill]]).
2. **Unstable use without opt-in: warning or error?** Recommend a warning (W3006) now, with `pudu release` refusing packages that use unstable features without listing them. An error would break every current `Std.Mobile` app on upgrade.
3. **Deprecation window.** The current policy is removal in the very next release after `deprecatedIn`. Recommend at least one minor release for stable APIs and none for unstable ones.
4. **Is Ark unstable as a whole?** Recommend yes, `@unstable("ark")` at module level, with per-module stabilization as layers firm up (`wiki/architecture/ARK.md:13`).
5. **Make `@since` mandatory for third-party packages?** Recommend opt-in through `[api] since = "required"`, and mandatory only for `Std`/`Ark` through CI.
6. **Are encoding-visible changes (field or variant reorder, derive-attribute edits) breaking?** Recommend a separate "encoding" class that fails `pudu api check` unless acknowledged, not automatic major bumps.
7. **Hooks versus post-pass.** Recommend a post-pass over a recorded use-to-declaration map if the checker already keeps one; otherwise the hooks in D.6. Needs a short code spike in phase 3.
8. **Should `@use_instead` allow a non-path hint (free text)?** Recommend no. Keep it a checked path, and put prose in the `@deprecated` note.

## Follow-ups

- **#1085, attribute parameters of declared sum types.** Attribute parameters are literal kinds only today (`src/Pudu/Frontend/Syntax/Tree.hs:150-157`). Declared sum types as attribute parameters would let lifecycle and other attributes take closed, checked choices, such as a stability state, instead of literal strings checked by convention. This design does not depend on #1085; it would tighten the `@unstable` and `@deprecated` arguments once it lands.

## Referenced by

[[architecture/_MOC]] · [[decisions/_MOC]] · [[ADR-0032-api-lifecycle]] · [[architecture/PACKAGES|Package System]]
