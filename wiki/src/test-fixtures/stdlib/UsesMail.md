---
type: module
path: "@root/test-fixtures/stdlib/UsesMail.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Mail]
---

# Uses Mail

## Purpose and interface

Checks the mail message builder. A header value that could end a header is refused, since a break there would let its supplier write headers of their own. Recipients copied without the others knowing stay out of the headers.

## Grill Log

- **Q:** Why are header breaks refused? **A:** A break in a header value would let whoever supplied it add headers, which is how bulk mail is sent through a contact form.

## Referenced by

[[00-INDEX]]
