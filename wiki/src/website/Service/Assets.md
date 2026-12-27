---
type: module
path: "@root/website/src/Service/Assets.pudu"
fidelity: Active
tags: [website, service, assets, cache]
aliases: [website Service Assets]
---
# Website Service Assets

Loads the stylesheets and scripts the site serves, joins their layered sources into one sheet per `SheetKind`,
compacts each sheet, and derives one version from the content of every asset.

Stylesheets are layered: tokens, base, frame, parts, art, then one file per page family. The layers load in that
order, so a later layer overrides an earlier one without repeating its selectors. The join keeps the order and refuses
a layer that is missing. `SheetKind` is a closed kind; a const factory table maps each kind to the list of its
source files, built once before any request.

The version is a digest of the content of every asset in the deployment, not a build counter. A change to one byte of
one asset changes that asset's address and the version of the sheet that includes it. Views do not spell the version.
They write a version token in each asset reference; the router replaces the token with the current version when it
writes the page, so every asset address is immutable and cached for a year. A page written before a change keeps
pointing at the old address, which still serves the old bytes.

The page families are `Common`, `Home`, `Packages`, `Playground`, `Download`, `Multiplatform`, `Blog` and `Community`.
`Multiplatform` is the layer `multiplatform` for the `/multiplatform` page. `Home` joins the layers `home`, `pudu`,
`try`, `posts` and `puda`, in that order: the news cards and the PUDA panel take their styles after the home layer and
before the runnable examples. `Blog` joins `posts` and `blog`. `Community` joins `community` and `puda`.

The drawing behind the PUDA panel, `art/puda.svg`, is written by [[website Art Puda]] and served as a file with the
motif patterns. The six motif patterns, `Field`, `Panel`, and the four blog covers, are written by [[website Art Motif]]. Each drawing is served under
its own file name from `files()`, with a moving drawing ending in `-moving.svg`, so a post's opening can take the moving cover of its category.

The link preview image, `pudu-lang-social.png` in `public/assets`, is served as a fixed asset with the icons. It is
1200 by 630 pixels, the size a large-card preview asks for. It carries the home page's tile pattern on the dark
ground, the P mark, the name `Pudu` and the tagline "Typed. Checked. Clear." The home page names it in its Open Graph
and Twitter metadata with the `summary_large_image` card, so a shared link shows the same ground as the home page.

Added in the video lessons work: the lesson player script is served at `lessons/player.js`, built from [[website Script Player]], and the `Lessons` sheet of the lesson stylesheet is layered over the posts, lessons and player styles.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `SheetKind` | closed kind | one joined sheet per page family and the shared base |
| `sourcesOf` | function | the ordered source files of a `SheetKind`, from a const table |
| `join` | function | concatenates layers in order and refuses a missing one |
| `compact` | function | removes comments and insignificant whitespace |
| `version` | function | one digest of the content of every asset |
| `token` | const | the text a view writes where the version belongs |

## Invariants

- Source order is fixed by the table; no caller reorders the layers.
- `version` depends only on content, so the same deployment yields the same version on every build.
- A missing source fails the build; no page is served with a partial sheet.
- Address strings contain only the version and the asset path.

## Grill Log

- **Q:** Use a build counter as the version? **A:** No. _Rationale:_ a counter changes on a rebuild that changed nothing, which defeats caching; a content digest changes exactly when bytes change. _Rejected:_ the build number and the release tag.
- **Q:** Let each view write its own asset address? **A:** No. _Rationale:_ a view that names a version drifts from the file it names; the router substitutes one token for all. _Rejected:_ a version literal in each template.

Resolved Grill Log: assets are joined in a fixed order, compacted, and addressed by a digest of their content, so a cached address never serves different bytes.

## Referenced by

[[website Web Assets]] · [[website AssetBuild]] · [[website View Layout]] · [[website Web Routes]] · [[website Art Puda]] · [[website Art Motif]]
