---
type: module
path: "@root/test-fixtures/stdlib/UsesYaml.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, yaml, parsing]
aliases: [Uses Yaml]
---

# Uses Yaml

## Purpose and interface

Executable fixture for [[Std Yaml]]. It decodes a deployment manifest held in a constant and checks
eighteen assertions in order, with nested depth and large-number cases after them. Its exported `main`
returns the number of held assertions.

The manifest has nested mappings, a sequence of mappings, a flow sequence, a nested sequence under a key,
a block scalar, a comment, and values whose kind depends on how they are written. The fixture checks that
top-level and nested keys are reached by path, that a bare number reads as a whole number, that a quoted
number stays text, that a boolean and a fractional value read as written, and that sequences keep their
length and order. It checks that block scalars keep their line breaks and that keys keep their written
order.

Malformed or unusual input is also checked. A tab used for indentation is refused with a tab-indent error.
An empty document or a comment-only document is empty, not an error. A key with no value under it holds
nothing, and a sequence written level with its key belongs to that key. Mappings nested 512 levels deep
decode, while 513 levels are refused at the line that opened the block past the bound. A whole number
larger than an Int is read as text.

## Grill Log

- **Q:** Why is a quoted number checked to stay text? **A:** Quoting is how a manifest writer asks for a
  string. The fixture requires `"3"` to read as text, so a quoting change is caught.
- **Q:** Why is an oversized integer read as text rather than refused? **A:** A large whole number that
  does not fit an Int is kept as its written text, so one oversized value does not stop the whole document
  from decoding.

## Referenced by

[[Std Yaml]] · [[Runtime Evaluation Spec]]
