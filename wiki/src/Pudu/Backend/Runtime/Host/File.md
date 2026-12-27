---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/File.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Files]
---
# Native Host Files

Export the family's runtime parts and their prerequisites.

Files, directories and links, each refusal worded as the interpreter's runtime words it.

`modifiedTime` (`host_modified_time`) answers the modification time in milliseconds since the epoch. The part of a millisecond below one millisecond is dropped.

## Grill Log

- **Q:** What does a failed file operation report? **A:** The host's message for the failure, never a partial result.

Operations are the portable POSIX ones behind feature-test macros; a failure answers the host message, never a partial result.

Whole-file reads use the byte-sequence bounds and decoding diagnostics from
[[Native Host Input]]. A bounded scan reports the leading byte of the first
invalid sequence.

## Referenced by

[[Native Host Runtime]] · [[Native Host Services]]
