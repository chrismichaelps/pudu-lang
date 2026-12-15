---
type: module
path: "@root/test/Pudu/CoreSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Core Contract Tests]
---
# Native Core Contract Tests

Export coreProperties. Nested nominal/callable type names display source names
while two modules' same-spelled declarations retain distinct identity.

## Grill Log

- **Q:** Does the property check both rendering and identity? **A:** Yes; nested names display their source names, while same-spelled declarations from two modules keep distinct identity.
- **Q:** Does a model-only test prove native execution? **A:** No; the property is registered in focused and complete runs and claims no native execution or semantic completeness.

Assert both the diagnostic-facing rendering and the nonconflation of canonical
owners. Register the property in focused and complete runs; no native execution
or semantic completeness is inferred from a model-only test.

## Referenced by

[[Pudu Core IR Module]] · [[Repository Test Runner]] · [[src/_MOC]]
