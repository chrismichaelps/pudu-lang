---
type: script
path: "@root/website/scripts/asset-build.pudu"
fidelity: Active
tags: [website, build, assets]
aliases: [website AssetBuild]
---
# Website AssetBuild

The build step that writes the versioned asset folder of a deployment and prints the version. It runs
after the static pages are written and before the output is packaged, so the folder it writes is the one
the pages reference.

It reads every stylesheet source through [[website Service Assets]], joins and compacts each `SheetKind`,
renders each drawing through [[website Art Motif]], and copies the public scripts and the browser program's
compiled output into the folder. The folder is named by the version, and every file is written beside
the others under that name. The step prints the version on one line and nothing else, so the build
script can capture it into the page token.

## Interface

| Item | Purpose |
| --- | --- |
| input | the source tree, the drawing table, the `public` folder, and the browser program's output |
| output | one folder named by the version, holding every served asset |
| stdout | the version, one line |

## Invariants

- The folder name is the only version; a second folder with a different name is an error.
- An asset whose bytes are unchanged keeps the same name and is not rewritten.
- A failure to read any source stops the build before any file is written into the output.

## Grill Log

- **Q:** Write the asset folder from the page build? **A:** No. _Rationale:_ a separate step can be
  run and checked on its own, and it prints the one value the pages need. _Rejected:_ asset writes
  interleaved with page writes.
- **Q:** Print more than the version? **A:** No. _Rationale:_ the build script captures stdout into the
  page token; any other line would become part of it. _Rejected:_ a log line on stdout.

Resolved Grill Log: the asset build writes one versioned folder and reports its version alone.

## Referenced by

[[website Service Assets]] · [[website Prerender]] · [[Vercel output builder]] · [[website Art Motif]]
