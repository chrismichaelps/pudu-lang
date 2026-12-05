---
type: documentation
path: "@root/website/README.md"
fidelity: Active
tags: [website, operations]
aliases: [Website Operations]
---
# Website Operations

Documents catalogue generation, focused Pudu checks, local serving, musl runtime construction,
adapter-free Vercel Build Output assembly, compressed upload, and production deployment.
`generate-catalog.sh` reads the standard library in batches of 40 sources by default;
`PUDU_CATALOG_BATCH_SIZE` trades compiler starts for peak memory while it runs.

Resolved Grill Log: commands name the ordinary and Lambda runtime artifacts plus the matching loader;
the guide does not imply that a macOS executable can run on Vercel or that deployment publishes the
private book.

Since #367 the guide states that packages reach the site through the function's cached GitHub overlay ([[website Service LivePackages]]) without a deployment, and that an optional `GITHUB_TOKEN` on the function raises its rate limit.
