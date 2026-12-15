---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Contacts.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, contacts, unstable]
aliases: [Std Mobile Contacts]
---

# Std Mobile Contacts

## Purpose and interface

Device address book queries, additions and deletions. Marked `@unstable("mobile")`.

- `type Entry = { id, name, phone, email }`, all text.
- `query(reported, limit, filter) -> Bytes`: `limit` of zero means 100. Answered by `View.ContactsList`.
- `add(reported, givenName, familyName, phone, email) -> Bytes` and `delete(reported, contactId) -> Bytes`,
  both answered by `View.Completed`.
- `parseList(payload) -> Array[Entry]`: reads the newline and tab separated reply.

## Grill Log

- **Q:** Why does a zero limit become 100?
  **A:** A query with no stated bound must still be bounded, so the default caps the reply at a size
  the bridge can carry.

## Referenced by

Std Mobile
