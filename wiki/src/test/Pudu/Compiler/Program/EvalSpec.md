---
type: module
path: "@root/test/Pudu/Compiler/Program/EvalSpec.hs"
fidelity: Active
aliases: [Program Evaluation Tests]
---
# Program Evaluation Tests

Export evalProperties, programEvaluationProperties, testProgramEvaluation and testLinkedNames. Programs
with imports are compiled and their entry evaluated: the data, protocol,
service, runtime, compiled-agreement and JSON and slot map change groups, the import-chain fixture
whose aliases must not be republished, and the default-scope fixture.

## Default scope (#639)

test-fixtures/defaultscope calls another module's function whose default
names that module's constant, from a module that declares its own constant
of the same name.

## Resolved Grill Log

The same-named caller constant catches the silent dynamic-scope case as well
as the undefined-name one; the expected value is the declaring module's.

## Grill Log

- **Q:** Why compile and evaluate programs with imports? **A:** Imported names are resolved across modules only when compiled, so the spec compiles the program before it evaluates the entry.
- **Q:** Why check linked names as their own property? **A:** A name must resolve to the same definition in both the data and protocol paths, which the linked-name test pins.

## Referenced by

[[Eval Call]] · [[src/_MOC]]
