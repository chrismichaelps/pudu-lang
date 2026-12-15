---
type: module
path: "@root/test-fixtures/stdlib/UsesXml.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, xml, parsing]
aliases: [Uses Xml]
---

# Uses Xml

## Purpose and interface

Executable fixture for [[Std Xml]]. It decodes a SOAP-style envelope held in a constant and checks
eighteen assertions, with the failing-input checks counted among them. Its exported `main` returns the
number of held assertions.

The envelope has a declaration, a comment, namespace prefixes, nested bodies, an attribute, a
self-closing element, an entity in text, and a CDATA section. The fixture checks that the root is found
past the declaration and comment, that a prefixed name is kept as written and can be split, and that
attributes, self-closing elements, and paths read as expected. Repeated elements are found in order, an
entity decodes to its character, CDATA is held exactly, and indentation between elements is not counted
as content. A built document encodes and decodes back to the same text.

The failing inputs are a mismatched closing tag, an unfinished element, and a document type declaration,
each of which must be refused. A numeric character reference decodes to its character, escaping covers
the five markup characters, and an attribute written twice is refused with its explanation. Nesting of 512
levels decodes. Nesting of 100000 levels is refused with a too-deep error carrying 1536 rather than
stopping the program.

## Grill Log

- **Q:** Should a document type declaration be skipped or refused? **A:** Refused. Skipping it would
  silently ignore entity definitions that can change the meaning of the text, so the fixture requires an
  error.
- **Q:** What happens to nesting beyond the bound? **A:** The parser returns a too-deep error at the
  point where the bound is passed. The fixture uses a depth far past the bound to confirm the run is not
  stopped.

## Referenced by

[[Std Xml]] · [[Runtime Evaluation Spec]]
