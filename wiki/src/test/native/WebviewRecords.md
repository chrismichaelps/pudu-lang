---
type: module
path: "@root/test/native/WebviewRecords.c"
fidelity: Active
aliases: [Webview Records Test]
tags: [module, test, desktop, webview]
---
# Webview Records Test

Checks [[Pudu Webview Records]] without a display: framing round trips with empty and control
characters, every malformed shape (no length, short data, missing comma, unterminated, empty
record, overlong length, too many fields), buffer measuring and short-capacity drains, NUL refusal,
and URL patterns including a wildcard that would otherwise cross a slash, a query or user-info.

## Grill Log

- **Q:** Is a record without a length accepted? **A:** No; every malformed shape is refused, including overlong lengths and too many fields.
- **Q:** Can a URL wildcard cross a slash, query, or user-info? **A:** No; such a wildcard is tested and refused.

## Referenced by

[[Desktop Webview Gate]] · [[Desktop Webview CI]]
