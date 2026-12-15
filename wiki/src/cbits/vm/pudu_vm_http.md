---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_http.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, http]
aliases: [VM HTTP Header Parser]
---

# VM HTTP Header Parser

## Purpose and interface

A single-pass parser for HTTP/1.1 header blocks, for the bytecode virtual machine. It follows the
header rules of RFC 9110 and matches the header-pair semantics of the evaluator byte for byte.

Behaviour:

- line endings may be CRLF or LF;
- the first line, the request or status line, is skipped;
- empty lines are ignored, including a trailing one;
- an obsolete line fold (a line that starts with a space or tab), an embedded CR or LF, a missing
  colon, or an invalid header name token makes the whole block malformed;
- leading and trailing ASCII whitespace is trimmed from each value.

Each pair is written as four 32-bit offsets and lengths, for the name and the value. The function
returns the number of pairs, which is zero when the block is empty, malformed, or overflows the
output.

## Grill Log

- **Q:** Why does the parser write offsets rather than copies? **A:** Each name and value is a view
  into the request buffer, so parsing allocates nothing.
- **Q:** Why reject an obsolete line fold rather than join the lines? **A:** RFC 9110 deprecates
  folding, so a request that uses it is treated as malformed, as the evaluator does.

## Referenced by

[[Backend Runtime]]
