---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/FileTransfer.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, transfer, unstable]
aliases: [Std Mobile FileTransfer]
---

# Std Mobile FileTransfer

## Purpose and interface

Background file download and upload on a mobile device. Marked `@unstable("mobile")`.

- `download(reported, url, destPath) -> Bytes`: starts a download to `destPath`.
- `upload(reported, url, srcPath, method) -> Bytes`: starts an upload; an empty `method` means `POST`.

Progress arrives as `View.TransferProgress(reported, percent)`, and completion as
`View.TransferDone(reported, ok, pathOrError)` for a download or `statusOrError` for an upload.

## Grill Log

- **Q:** Why is the default method applied here rather than by the bridge?
  **A:** An empty string means the caller did not choose a verb, so this module supplies `POST` before
  the request is encoded.

## Referenced by

Std Mobile
