---
type: module
path: "@root/website/src/Web/Assets.pudu"
fidelity: Active
tags: [website, http, assets]
aliases: [website Web Assets]
---
# Website Web Assets

Routes the static files a page fetches. `routes` returns four GET routes:

| Route | Source | Cache policy |
| --- | --- | --- |
| `/assets/:name` | `Assets.fixed` | `DAILY` |
| `/assets/:version/*name` | `Assets.read`, or `Assets.read` with the version checked | `FOREVER` for a published version, `CHECKED` when the version is `Assets.LOCAL_VERSION` |
| `/favicon.ico` | `Assets.root` | `DAILY` |
| `/site.webmanifest` | `Assets.root` | `DAILY` |

The fixed `/assets/:name` route is listed before the versioned one, because the versioned route also
matches an address with nothing below the version. A missing asset answers `404` with the text
`asset not found`. A found asset is sent with its media type and the cache policy for its route.

The three policy constants are `FOREVER` (`public, max-age=31536000, immutable`), `DAILY`
(`public, max-age=86400, stale-while-revalidate=604800`), and `CHECKED` (`no-cache`), the last used for
files served from the local sources, which change on every build.

`versioned` rewrites the body of an HTML response through `Assets.versioned` so the page names its
assets with the version it was built for. Only responses whose `content-type` starts with `text/html`
are rewritten; any other response is returned unchanged. `middleware` applies `versioned` to every
response a router answers, using the same version.

Resolved Grill Log: one route per cache policy is kept out of the design; the versioned route sends
`CHECKED` only for the local version so a development build is never held by a browser, and every
published version is immutable.

## Grill Log

- **Q:** Should a page name its assets by a version? **A:** Yes; the page is rewritten with the version it was built for, so a published address never changes what it answers.
- **Q:** Which cache policy does a local build use? **A:** `no-cache`, so a development build is checked on every load.

## Referenced by

[[website Web Routes]] · [[website Service Assets]] · [[website Web Answers]]
