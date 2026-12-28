---
type: module
path: "@root/src/Pudu/Package/ProjectFile.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, manifest]
aliases: [Package Project File]
---

# Package Project File

## Purpose

Read the text of `pudu.toml` and `pudu.lock`. Every command that reads a project's manifest or lock
file goes through this one reader, so a file that cannot be read is reported the same way everywhere.

## Interface

```haskell
readProjectFile :: FilePath -> IO (Either Text Text)
```

`Left` carries the reason: the operating system's message for a file that cannot be opened, or the
path followed by "is not UTF-8 text" for a file whose bytes do not decode.

### Governance

- **The bytes are decoded as UTF-8, whatever the terminal's encoding.** A file written in another
  encoding is an answer, not a stop. The caller receives `Left` and decides how to report it.
- **Nothing is thrown.** An I/O failure is caught and returned as text, so a command that reads a
  manifest it does not need can continue.
- **The reader does not parse.** TOML and lock syntax are read by [[Package Lock]] and the manifest
  parser after this step.

### Linkage

- **Requires:** the bytes library and `text`.
- **Consumed by:** [[Package Install]], [[Package Expand]], [[Package Workspace]],
  [[Compiler Manifest]] and [[Lifecycle Settings]].

## Algorithm

Read the whole file as bytes. Decode the bytes as UTF-8. Return the text, or a `Left` naming the
path when decoding fails. An I/O failure from the read is returned as the exception's text.

## Negative Logic (Prohibited Paths)

- No stop on a file that is not UTF-8.
- No byte-order detection or other encoding guessed from content.
- No parsing of the text.

## Grill Log

- **Q:** Should a file that is not UTF-8 stop the tool? **A:** No. It is returned as `Left` with the
  path named, and each caller decides whether that file is needed. Commands that do not read the
  file are not affected.
