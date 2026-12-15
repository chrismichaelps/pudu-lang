---
type: module
path: "@root/test-fixtures/stdlib/UsesConnectionString.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database, security]
aliases: [Uses Connection String]
grammar: "[[grammar/pudu]]"
---

# Uses Connection String

## Purpose and interface

Executable fixture for `Std.Db.ConnectionString`. The file header states that what the parser accepts is the whole of what the program will dial. It checks the accepted forms (full URI, default port, percent-decoded password and database name, bracketed IPv6 host) and the refusals: another database's scheme, a URI with no TLS setting or a TLS setting other than disable, options nobody checks, missing user, host, or database, a second at-sign in the authority, a path separator in the database name, a fragment, out-of-range or non-numeric ports, unbracketed IPv6, bad escapes, and connect timeouts that are zero, non-numeric, repeated, or above one hour. The default connect timeout is checked against `Session.DEFAULT_CONNECT_MILLISECONDS`.

## Grill Log

- **Q:** Why is an unrecognised URI option refused rather than ignored? **A:** The file comment says a URI that says something the program does not act on is a URI whose author believed something untrue. Refusing the option keeps the written intent and the program's behaviour in agreement.

## Referenced by

[[00-INDEX]]
