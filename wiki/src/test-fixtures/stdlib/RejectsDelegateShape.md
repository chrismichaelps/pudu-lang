---
type: module
path: "@root/test-fixtures/stdlib/RejectsDelegateShape.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Delegate Shape]
grammar: "[[grammar/pudu]]"
---

# Rejects Delegate Shape

## Purpose and interface

Refusal fixture for a foreign delegate whose method list does not match the declared callbacks. It declares two callbacks, `Ping` and `Late`, collects them in `callbacks Events`, and then declares `delegate Watcher for Events` with three methods: `ping`, `late`, and `missing`. Only `ping` and `late` correspond to declared callbacks, so the `missing` method is refused. The file's comment gives the rules: a selector names one segment per argument, a delegate method receives its object where the context is declared, and every method is a member.

## Grill Log

- **Q:** Why is the delegate refused? **A:** The declaration comment says every delegate method is a member, and the method named missing has no declared callback behind it.

## Referenced by

[[00-INDEX]]
