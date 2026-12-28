---
type: architecture
fidelity: Active
tags: [architecture, website, ssr, vercel]
aliases: [Pudu Website Architecture]
---
# Pudu Website Architecture

## Purpose

Serve the language documentation and complete generated API catalogue from a Pudu application, with
the same routes and rendering used by the local server, static capture, and Vercel function.

## Dependency direction

Dependencies point downward, one layer to the next:

| Layer | Modules | Depends on |
| --- | --- | --- |
| Entry points | `Main`, `Render`, `Prerender`, `Function` | the routers, the application, `Config`, `Site`, `Edge` |
| Routers | [[website Web Routes]], [[website Web Dynamic]], [[website Web Playground]], [[website Web PackagePages]] | the application, [[website Web Answers]], [[website Web Access]], views |
| Application | [[website App Static]], [[website App Dynamic]], [[website App Messages]], [[website App Rules]], [[website App Pipeline]], [[website App Playground]], [[website App Logging]] | services, views, `pudu-lang-mediator`, `pudu-lang-log`, `pudu-lang-validator` |
| Views | `View.*` | domain values, `Art.*`, `Seo`, `Constants` |
| Services | `Service.*` | domain values, generated data, `Assets` |
| Art | `Art.*` | `Art.Mark` and `Art.Icon` only, plus `Art.Motif` over `Art.Mark`; nothing of the site |
| Domain | `Domain.*` | nothing of the site |

`SearchIndex` reads [[website Service Catalog]] to write the generated compact search database.
Routers never import services directly for a page: every page and playground command is a message.

## Application layer

Every page and playground command is a typed `pudu-lang-mediator` message
([[website App Messages]]). A router reads the request, builds the message, sends it to the
application's mediator, and turns the outcome into a response through [[website Web Answers]]. The
mediator is built once per process — by `Main`, `Render`, and `Prerender` over [[website Site]]
([[website App Static]]), and by `Function` over [[website Edge]] ([[website App Dynamic]]) — so a
request pays one lookup and the closures of the layers it passes through.

Each message passes the same layers, outermost first: an alarm that writes an error event for a fault
(a crash, a missing or mismatched route), the `pudu-lang-mediator` logging recorder, the
`pudu-lang-validator` rules of [[website App Rules]], the playground's admission behaviors and run
audit ([[website App Playground]]), then the handler, which calls the same service and view the router
calls. Validation bounds what a reader can send — 512 characters of search, 256 of a filter or a
name — and answers a no-index `400` that names the field without echoing the value; every value the
site answered before still answers the same way.

Logging is `pudu-lang-log` on standard error ([[website App Logging]]): one access event per request
([[website Web Access]]), never with its query string, plus the mediator's failures, plus every
playground run without the reader's address. `PUDU_SITE_LOG_LEVEL` sets the least severe event and
`PUDU_SITE_LOG_FORMAT` chooses `text`, coloured `console` (the development script's default), or
`json` (the function's). The renderer and the prerender write warnings and worse unless a level is set.

[[website Config]] reads every setting through `pudu-lang-validator` rules and refuses startup with
every wrong setting named at once, the site's and the playground's together.

The website is a Pudu project: `website/pudu.toml` names the three packages and `website/pudu.lock`
pins them. `pudu install --locked`, run in `website/` by the development script, the Vercel build, and
every workflow that compiles the site, fetches them into the ignored `website/deps/`.

## Documentation

The language documentation is Markdown in `website/docs/`, one file per page named `NN-slug.md`.
[[website Service Docs]] loads the files once, before any request, in the order their numbers give;
[[website View Markdown]] and [[website View MarkdownInline]] render a documented subset of Markdown
into typed `Std.Html` trees, so no page can inject markup; [[website View Docs]] lays a page out with
the page list, the article, and its contents. The pages are part of the crawlable static graph:
`Seo.paths` lists `/docs` and every page, so the prerender and the sitemap agree. The dynamic function
never loads them.

Config and Error are leaf policies used from the composition edge. SEO owns canonical metadata,
structured data, robots policy, and sitemap rendering; views choose page facts but do not spell tags.

Domain code knows no HTTP or HTML. Services know catalogue and query
values, not requests. Views receive values and return typed `Std.Html` trees. The static router owns
the complete crawlable documentation graph. The dynamic router owns only search and the no-index
fallback, so the Lambda closure does not retain static-page machinery. Public package documents are a
second generated catalogue: `website/scripts/generate-packages.mjs` copies GitHub repository facts,
profiles, latest-release files, generated API summaries, and recent public issues and pull requests
at build time. The local router and
prerender use the full snapshot; the Lambda loads only its compact project documents, including
declaration search facts, for `/packages/search` and `/packages/suggest`. Recent discussion bodies live in separate static
documents. A package with invalid Pudu source omits its API reference but does not stop
the catalogue and source pages from deploying. Missing snapshot files or malformed project names
fail startup rather than publishing incomplete source pages.

## Downloads

The archives `/download` offers are read from `website/data/releases.json`, which
`website/scripts/generate-releases.mjs` writes from the published releases before a deployment.
website Service Releases loads that document once, before any request, so the page is part of
the static graph and answers from the CDN: a reader waits for no API, and a rate limit or an outage
at the forge cannot take the download page down. A new release reaches the page on the next
deployment, which is the trip its announcement takes anyway.

The page publishes each archive's SHA-256 beside it, fetched from the checksum the release itself
publishes rather than recomputed, so the page cannot disagree with the file it links to. A document
that carries no archive stops the site from starting rather than serving a page with nothing to take.

## Search contract

Search data is generated from the validated `pudu doc --json` catalogue before deployment, as the
`PUDU-SEARCH-2` compact index described in [[website Service Catalog]]. The
dynamic function receives only fields required by query matching and result rendering. It never
reparses source files and never owns a second documentation truth.

A query is parsed into independent name terms, an optional Pudu type shape, an optional module
filter, an optional declaration-kind filter, and exact-name intent. `module:Std.List`, `kind:fn`, and
`is:exact` are the closed filter vocabulary. A type may follow `::`; a filter-free query containing
`->` is also a type query. Unknown `name:value` tokens remain ordinary search terms.

Cheap scope and token tests run before type-shape comparison. Ranking is deterministic: exact module
leaf intent, exact qualified and unqualified names, prefixes, complete token matches, structural
type matches, and documentation matches descend in that order, with qualified name as the stable
tie-break. A plain `List` query surfaces every `Std.List` declaration before unrelated names that
contain `list`; the result bound is large enough to keep the complete current module visible.

Pudu type matching preserves concrete constructors, references, mutability, result channels,
constraints, and argument order. It normalizes insignificant whitespace, case for search, and
single-letter generic placeholder names. It applies no alias, trait-lookup, or argument-reordering
rules beyond those. Ranking fixtures assert top-hit and top-N positions, not only presence.

Every public standard-library declaration must carry a non-empty source-owned summary. Richer
comments may add usage, parameter, return, failure, and example sections. Symbol pages render that
material and related declarations without inventing semantics in the view layer. Documentation
examples join the executable example gate before publication.

## Art layer

Drawings and icons are built from constants and need nothing of the site. [[website Art Mark]] holds the
two outlines of the logo's short P. [[website Art Motif]] draws each `MotifKind` as a grid of tiles: a
square, a square with one end rounded, or a quarter of a disc, each in one of six blues. `Field`
is the home banner's pattern and the only one whose tiles move; `Panel` is the still pattern of the dark
containers. Both SVGs are written at compile time as `art/field.svg` and `art/panel.svg`.

The wave is a CSS animation of 9000 ms per cycle. Each tile starts with a negative delay set by its
diagonal position, so the wave reaches the next diagonal every 600 ms and every tile is already moving when
the drawing opens. The animation is declared only under `prefers-reduced-motion: no-preference`, so a reader
who asks for less motion sees the still pattern.

Dark containers (the banner and the tiled panels) take the same `art/panel.svg` as their
ground, with a gradient that keeps the text legible. They share one tiled ground rather than each drawing
its own.

[[website Art Icon]] holds the seventeen line icons in `currentColor`. [[website Art Device]] draws the phone
scenes of the multiplatform page. The masthead and the footer show the logo in its own colours. Colour is
written in the stylesheet, and fonts are Inter and JetBrains Mono, both self-hosted under the Open Font License.

## Multiplatform page

`/multiplatform` ([[website View Multiplatform]]) has a hero with the five targets (Android, iOS, Web, Desktop,
Server), a choice of how much to share, a choice of where to run, a sample program with its phone drawing, a
terminal window of commands, questions in disclosure elements, and a closing panel.

Both choices are groups of radio buttons. Each option's panel is shown by CSS when its radio is checked, and
the arrow keys move between options. The page carries no script: the section bar's links go to the fragments
of the sections.

## Playground layout and program arguments

[[website View Playground]] lays the page as a toolbar over two panes, the editor and the output, separated by
a splitter. The toolbar holds the program arguments field, `playground-arguments`, of at most 1000 characters.
The share panel carries the arguments in the share link, and the page reads them back from the `arguments`
query parameter.

The arguments travel as one line through four layers:

| Layer | Rule |
| --- | --- |
| view | the field and the `arguments` query parameter, bounded to 1000 characters |
| wire | the request JSON carries `arguments` beside `source` and `action` |
| service | refused over 1000 characters or with a null character; split at spaces, with double quotes keeping spaces together; the cache key includes the arguments |
| sandbox | the words follow `--` in the `run` invocation of `website/playground/sandbox.sh`, where the program reads them with `arguments()` |

## Patterns

| Pattern | Where |
| --- | --- |
| Facade / Adapter | [[website Service Articles]] over the documentation package |
| Chain of Responsibility / Decorator | the middleware of [[website App Pipeline]] |
| Strategy / Template | [[website View Layout]] `page` with `FrameKind` |
| Strategy | fillers of [[website Service LivePackages]] |
| Factory tables keyed by an enum | [[website Art Motif]], [[website Art Icon]], the forms of [[website Domain Declaration]], `SheetKind`, [[website View Tone]] `ToneKind`, `SectionKind`, [[website View Banner]] `BannerKind`, `FrameKind`, [[website Domain ProjectTab]] `TabKind`, `TalkKind` |
| Flyweight | markup rendered once at compile time |
| Mediator | the App handlers of [[website App Messages]] |
| State | `home/try.js` |
| Observer | browser events |

## Assets

[[website Service Assets]] joins the layered stylesheet sources into one sheet per `SheetKind`, compacts
them, and derives one version from the content of every asset. Views write a version token; the router
replaces it, so each asset address is immutable and cached for a year. [[website Web Assets]] serves every
asset from one route, admitting only plain lower-case path segments and answering each media type from a
const table. [[website AssetBuild]] writes the versioned asset folder of a deployment and prints its version.

## Browser entry point

The search dialog runs [[website Browser]] in the browser. The program is written in Pudu, compiled natively
to C11, then compiled to WebAssembly with [[website browser runtime]] and built by [[website browser build]].
It reads one query line and the compact index, and writes the markup of [[website View Suggest]]. It runs
one instance per query and holds no state between queries.

## Shared ranking and view

Static pages published ahead of time, the dynamic function, and the in-browser program share one ranking
and one view. The compact index is the common data: the prerender and the function read the same
`PUDU-SEARCH-2` file, the browser program runs the same ranking over it, and every answer is rendered by
[[website View Suggest]] or [[website View Dynamic]]. A fixture asserts that the browser program and the
server agree on the top hit for a set of queries.

## Rendering and deployment

The local entry point starts `Std.Http.Server`. `Function.pudu` serves the Lambda Runtime API through
`Std.Http.Server.Lambda`, and `Prerender.pudu` calls the same router directly for every crawlable path.
The Vercel deployment therefore contains no JavaScript request adapter and no second search or page
implementation.

The deployment runtime is built against musl. The normal runtime keeps musl's standard interpreter
for Linux hosts. A Lambda copy points to `/var/task/ld-musl-x86_64.so.1`, and the matching loader is
packaged beside the Pudu function. The musl-built `libffi`,
`zlib`, `ncursesw`, and `gmp` shared libraries named by dependency inspection are packaged
beside it. Lambda ELF dependencies name their `/var/task` files directly so Vercel's host
`LD_LIBRARY_PATH` cannot substitute incompatible glibc libraries.
The function package preserves the generated compact search database under `/var/task`; full
`website/data/api.json` remains a build input for static documentation only.
CI proves the attached Pudu program first on Alpine and then in Amazon Linux 2023 with the same
`/var/task` layout used by Lambda.

Vercel wraps its HTTP request document in the invocation event's textual `body`. The Pudu function
unwraps that one transport envelope, then applies the same path and query rules as local routing.
Function metadata supplies the canonical production origin so dynamic pages agree with static SEO
metadata after promotion.

Static HTML, the versioned stylesheets, scenes, scripts, fonts, and the two supplied logos are served
from Vercel's CDN and from Pudu routes locally, through [[website Web Assets]]. The generated API catalogue comes from `pudu doc --json`, so public documentation
cannot drift silently from the compiler's current declarations. Canonical documentation remains
server-rendered HTML even when build-time capture makes delivery static.

Search result URLs are crawlable so a `noindex,follow` directive can be read, but they are excluded
from the sitemap. Canonical module and symbol URLs are linked from complete HTML indexes. One root
XML sitemap covers the current catalogue while it remains below the protocol's 50,000 URL limit.

## Grill Log

- **Q:** Reimplement requests or search in JavaScript for Vercel? **A:** No. _Rationale:_ the product
  is evidence that Pudu can serve its own production documentation surface. _Rejected:_ a separate client-side adapter with duplicate routing, ranking, or rendering.
- **Q:** Load the catalogue for every invocation? **A:** No. _Rationale:_ the Pudu function loads it
  before entering the Lambda invocation loop, so warm invocations reuse the same values. _Rejected:_
  repeated catalogue decoding inside the request callback.
- **Q:** Treat search as one case-insensitive substring? **A:** No. _Rationale:_ names, module scope,
  declaration kind, prose, and Pudu type structure carry different intent and need separate parsing,
  prefilters, and ranking evidence. _Rejected:_ one score chosen by the first matching field.
- **Q:** Hand-maintain thousands of API records? **A:** No. _Rationale:_ the compiler already owns
  names, kinds, signatures, and documentation. _Rejected:_ a second catalogue source.
- **Q:** Build a native artifact on macOS and deploy it to Linux? **A:** No. _Rationale:_ CI builds
  the x86-64 runtime against musl and proves its Lambda layout on Amazon Linux 2023. _Rejected:_
  committing a local binary as a portable release.
- **Q:** Force every Linux Pudu bundle to use Lambda's `/var/task` loader path? **A:** No. _Rationale:_
  the ordinary runtime remains suitable for Linux hosts; only its Lambda copy receives the platform
  interpreter path. _Rejected:_ making a serverless packaging detail part of every Linux bundle.
- **Q:** Assume requested static linker flags made every C library static? **A:** No. _Rationale:_
  dependency inspection showed four dynamic musl libraries, so the Lambda artifact carries the exact
  files it names and searches beside itself. _Rejected:_ calling an artifact self-contained without
  executing it on a host where those libraries are absent.
- **Q:** Rely on `$ORIGIN` alone for Lambda library selection? **A:** No. _Rationale:_ Vercel injects
  host library paths ahead of the package and musl can select same-named glibc objects. Direct
  `/var/task` dependency names make the selected files deterministic. _Rejected:_ accepting a clean
  Amazon Linux container as proof of Vercel's different environment.
- **Q:** Name the dynamic function `index.func`? **A:** No. _Rationale:_ that function path shadows
  the static root page before the explicit root rewrite. _Rejected:_ invoking Pudu for a page already
  present in static output.

- **Q:** Route pages through a mediator rather than calling services from the router? **A:** Yes.
  _Rationale:_ validation, logging, admission, and failure translation apply to every page and command
  once, and a new route gains them by sending a message. _Rejected:_ the same checks repeated per
  route; a middleware that cannot see typed messages.
- **Q:** Reject an oversized query or truncate it? **A:** Reject with a no-index `400`. _Rationale:_
  a reader sees why nothing matched rather than results for a query they did not send; suggestions
  keep truncating within a hard limit because the box asks while a reader types. _Rejected:_ silent
  truncation everywhere.
- **Q:** Log to standard output? **A:** No. _Rationale:_ the renderer writes its response envelope
  there. _Rejected:_ a log file the function's read-only file system would refuse.

Resolved Grill Log: one Pudu rendering and search core, Pudu-native runtime edges, generated API
data, typed HTML, explicit errors, and no reverse dependency from domain or services into transport.
