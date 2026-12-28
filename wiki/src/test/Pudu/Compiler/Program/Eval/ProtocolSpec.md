---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/ProtocolSpec.hs"
fidelity: Active
tags: [module, test, eval]
aliases: [Protocol Spec]
---
# Protocol Spec

## Purpose and interface

`testProtocolEvaluation` runs the protocol fixtures and requires exact rendered answers from each, with one counterexample per check.

## Coverage

`UsesServerFiles` expects 53: files are sent whole, in part and conditionally, and uploads reach the disk in pieces. `UsesHttpService` expects 62: connections are used again, and a failing service is left alone until it recovers.

## Grill Log

- **Q:** What do the two new checks pin? **A:** The server file answers, expected as 52, and the held service connections, expected as 62, each as one counterexample.
