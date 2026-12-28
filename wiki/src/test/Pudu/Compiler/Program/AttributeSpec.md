---
type: module
path: "@root/test/Pudu/Compiler/Program/AttributeSpec.hs"
fidelity: Active
tags: [module, test, attributes]
aliases: [Program Attribute Spec]
---
# Program Attribute Spec

## Purpose and interface

Export `testDeclaredAttributes`, one IO property registered in [[Program Spec]] as "every attribute names a declaration of its kinds".

## Algorithm and invariants

Compile fifteen fixtures with the shared complete-program runner [[Program Test Common]] and compare each fixture's exact diagnostic code list:

| Fixture | Expected codes | Refusal |
|---|---|---|
| [[src/test-fixtures/attributes/DeclaredAttribute]] | none | declared attributes with arguments of their kinds are accepted |
| [[src/test-fixtures/attributes/UnknownAttribute]] | E3104 | an attribute nothing declares |
| [[src/test-fixtures/attributes/WrongAttributeArgument]] | E3105 | an argument of the wrong literal kind |
| [[src/test-fixtures/attributes/RepeatedDeclaration]] | E3106 | a second declaration of one attribute name in one module |
| [[src/test-fixtures/attributes/apart/Main]] | none | two modules declare `default` with different arguments, each read by its own derived trait |
| [[src/test-fixtures/attributes/apart/Misfit]] | E3105, E3105, E3105 | three values that a derived trait's module refuses |
| [[src/test-fixtures/attributes/apart/Own]] | E3105 | a type refused by its own module's declaration, though an import would accept it |
| [[src/test-fixtures/attributes/UndeclaredRead]] | E3104 | a derive reading an undeclared attribute |
| [[src/test-fixtures/attributes/UnsupportedKind]] | E1069 | a parameter kind that is no literal |
| [[src/test-fixtures/attributes/RepeatedFieldName]] | E3093 | two fields written under one name |
| [[src/test-fixtures/attributes/RepeatedVariantName]] | E3093, E3093 | two variants written under one name, one refusal per derive |
| [[src/test-fixtures/attributes/RepeatedPayloadName]] | E3093 | two named payload fields written under one name |
| [[src/test-fixtures/attributes/SkippedName]] | none | a skipped field shares a name with a written field |
| [[src/test-fixtures/attributes/DefaultMisfit]] | E3105, E3105, E3105, E3105, E3105 | five defaults a field cannot hold |
| [[src/test-fixtures/attributes/MisreadKind]] | E3105, E3105, E3105, E3105 | four derive reads a declaration does not allow |

Each fixture must produce exactly its listed codes, so a missing or extra diagnostic fails the property.

## Grill Log

- **Q:** Compare exact code lists or only presence? **A:** Exact lists. An extra diagnostic is as wrong as a missing one, so each fixture is pinned to its single refusal.
- **Q:** One property for six checks? **A:** One registry entry per attribute feature; the fixtures share the declaration rules and run through one runner.

## Referenced by

[[Program Spec]] · [[Declared Attributes Delivery]] · [[Type Check Attribute]] · [[Program Test Common]]
