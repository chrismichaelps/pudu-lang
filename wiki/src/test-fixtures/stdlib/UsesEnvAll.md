---
type: module
path: "@root/test-fixtures/stdlib/UsesEnvAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, environment]
aliases: [Uses Env All]
---

# Uses Env All

## Purpose and interface

Checks every export of the environment module against what the machine supplies: the argument count and list, indexed access outside the list, flag presence and the absence of a flag nobody passed.

## Grill Log

- **Q:** What is checked when no arguments are given? **A:** The count is zero and the index check still answers nothing, so the checks hold for any invocation.

## Referenced by

[[00-INDEX]]
