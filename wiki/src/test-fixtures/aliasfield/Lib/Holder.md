---
type: module
path: "@root/test-fixtures/aliasfield/Lib/Holder.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, alias]
aliases: [Alias Field Holder]
---

# Alias Field Holder

## Purpose and interface

Defines the record `Holder` with a field `name` of type `Names.Name` and a field `admits` of type `Names.Gate`. The
types are aliases declared in another module, so the fixture checks that a field typed through an imported alias
takes the aliased type.

## Grill Log

- **Q:** Why type the fields through another module's aliases? **A:** An alias must stand for the type it names
  when it is used from a different module, and a record field is the place where that is observed.

## Referenced by

aliasfield/Main · aliasfield/Lib/Names
