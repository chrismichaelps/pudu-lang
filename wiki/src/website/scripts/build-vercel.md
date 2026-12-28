---
type: script
path: "@root/website/scripts/build-vercel.sh"
fidelity: Active
tags: [website, vercel, build]
aliases: [Vercel output builder]
---
# Vercel Output Builder

Produces a Build Output API v3 directory at `website/.vercel/output`. It requires `PUDU_SITE_URL`, the canonical
HTTPS origin, and refuses to run without it. It installs the locked website dependencies with
`pudu install --locked`, so nothing newer than the lock is taken.

The build runs in this order:

1. Checks `PUDU_PLAYGROUND_RUNNER`. It must be `off`, `local`, or an `https://` runner address; the default is
   `local`. The value is written into the function configuration. The runner's secret is not: it is the project
   environment variable `PUDU_PLAYGROUND_TOKEN`, read by the function at run time.
2. Checks the musl Lambda runtime and loader, and the musl `libffi`, `zlib`, `ncursesw`, and `gmp` libraries
   beside them. The paths default to `dist/` and can be set with `PUDU_LAMBDA_RUNTIME`, `PUDU_MUSL_LOADER`, and
   `PUDU_MUSL_LIBRARY_DIR`. A missing file stops the build with the script that builds it named.
3. Clears the output and creates `dynamic.func` with its data, examples, and static folders.
4. Unless `PUDU_PACKAGES_FROM_GITHUB=0`, runs `website/scripts/generate-packages.mjs`. When it writes
   `packages.json`, the function receives that file, the snapshot's `files`, `docs`, and `discussions` folders,
   and the avatars are copied to `static/packages/avatars`.
5. Copies the musl loader and libraries into the function.
6. Builds the search dialog's program with `website/browser/build.sh`, then runs `website/src/AssetBuild.pudu`
   over the static folder. Its last output line is the asset version, and the script stops when that folder is
   not written.
7. Copies `website/browser/.build/search-index.txt` into the function as `website/data/search-index.pudu-data`,
   and the playground examples into `website/playground/examples`.
8. Builds `website/src/Function.pudu` into `bootstrap` with `--runtime` set to the musl runtime.
9. When the runner is `local`, also copies the runtime as `pudu`, the library `packages/pudu/v0.1/lib`, and
   `website/playground/sandbox.sh` into the function. It then copies each playground example to a folder of its own
   as `Main.pudu`, the name a run gives it, and runs `pudu prepare` over them with `PUDU_LIB` set to the copied
   library. The prepare checks every module of that library and the examples, and keeps the products in the library's `.products` file ([[Pudu CLI Prepare]], [[Cache Pack]]). A reader's
   run therefore checks only the reader's program.
10. Runs `website/src/Prerender.pudu` over the output directory. It sets the site URL, asset version, catalogue,
   packages path, docs path, blog path, releases, documents, release notes, examples, runner, `PUDU_PLAYGROUND_ISOLATION=confined`,
   and a token (`PUDU_PLAYGROUND_TOKEN`, defaulting to `prerender`). The prerender writes the pages and the routing.
11. Writes `.vc-config.json` into the function: runtime `provided.al2023`, handler `bootstrap`, architecture
   `x86_64`, a 60 second maximum duration, and the environment for the site URL, asset version, runner, packages,
   JSON logs, confined isolation, compiler, library, sandbox, and `/tmp` as the workspace.

The function receives the pages' search and suggestion data and the package snapshot; the static pages come from
the prerender. Nothing is written as JavaScript: the function is the Pudu program compiled for the musl runtime.
The compiler attaching the program and the runtime must come from the same checkout.

Resolved Grill Log: the runtime is musl-linked so it starts on the platform's Lambda image beside its loader.
A JavaScript adapter was rejected because it kept a second, untested copy of the ranking and the page.
The function is named `dynamic.func`, avoiding the root-path shadowing caused by `index.func`.

## Routing comes from the prerender (#357)

The script does not write the routing file. It passes the Build Output directory to
[[website Prerender]], which writes the pages and the routing through [[Std Site]]: the redirect, asset
cache policies, function routes, and page rewrites are derived from the rendered files.

## Package detail in the function (#367)

The function bundle carries the snapshot's `files/`, `docs/`, and `discussions/` beside `packages.json`,
because the function answers every package page.

Resolved Grill Log: avatars stay static files; everything a package page reads travels with the function.

## Assets and the browser program

The script runs [[website AssetBuild]] after the browser program is built, so the versioned asset folder holds
the stylesheets, the scenes, the public scripts, and the digest-named search module from
[[website browser build]]. The asset folder is served by the function route of [[website Web Assets]] and by
the CDN; each address is immutable.

## Grill Log

- **Q:** Is the complete JSON catalogue parsed during a cold start? **A:** No; the function uses a compact search index derived at build time, and the full catalogue is used only for static generation.
- **Q:** Is a JavaScript adapter used for the function? **A:** No; the function is the Lambda-targeted musl runtime with its loader.
- **Q:** Why prepare copies rather than the example files? **A:** Each example is a `module Main`, and a file of another name does not compile as one, so it would be left out (#1500).

## Referenced by

[[website Site]]
