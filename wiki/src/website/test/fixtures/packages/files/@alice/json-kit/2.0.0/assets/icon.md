---
type: module
path: "@root/website/test/fixtures/packages/files/@alice/json-kit/2.0.0/assets/icon.bin"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, fixture, packages, binary]
aliases: [JSON Kit Icon Fixture]
---

# JSON Kit Icon Fixture

## Purpose and interface

A ten-byte binary file in the `json-kit` 2.0.0 package fixture, under `assets/`. It holds the eight-byte PNG
signature followed by two more bytes. It is not a decodable image.

It is a non-text asset beside the package sources, so package handling meets a binary file in the same tree
as the Pudu modules.

## Grill Log

- **Q:** Why is the file a truncated PNG signature rather than a full image? **A:** The fixture needs a
  non-text file the package readers treat as an asset. The signature alone identifies the type without
  adding an image to the repository.

## Referenced by

website/_MOC
