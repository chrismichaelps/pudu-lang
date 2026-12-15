---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Xml.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native XML Kernels]
---
# Native XML Kernels

Export the family's runtime parts and their prerequisites.

Decode a document's root element into `Std.Xml.Tag` boxes, or nothing where the interpreter's reader answers nothing: prolog skipping, attributes, comments, CDATA, instructions, text with entity decoding and the 512 depth bound.

## Grill Log

- **Q:** What does the XML reader answer for input it cannot read? **A:** Nothing, where the interpreter's reader answers nothing.

Field positions and variant indexes arrive as integers from lowering. A refusal releases what was built.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
