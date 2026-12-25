---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduLater.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, events, background]
aliases: [Android Later]
---

# PuduLater

## Purpose and interface

Holds host events that may arrive while no activity exists, so that they reach the program when it next starts. A background receiver or job uses it to report what it saw. The program runs inside the activity, so an event that arrives with no activity is kept until one exists.

```java
final class PuduLater
static void deliver(context, kind, tag, text, detail)
static void flush()
```

`deliver` takes the application context, the event kind, the tag, the text and the detail word. `flush` takes no arguments.

## Behaviour

- `deliver` sends the event on the main thread when the activity exists.
- When no activity exists, `deliver` writes the event to private preferences. There is one entry per kind and text. A later event with the same kind and text replaces the earlier entry.
- `flush` runs once after the program starts. It sends each kept event, oldest first, and then forgets it.

## Invariants

- At most one kept entry exists for each pair of kind and text.
- A kept entry is sent once and then removed, so `flush` never sends an event twice.
- An event delivered while the activity exists is never kept.

## Negative Logic

- No start of the program from a receiver or a job. The system does not let a background receiver open an activity, so the event waits instead.
- No merging of different texts. Two events of one kind with different texts are both kept.

## Dependencies and consumers

Depends on [[PuduActivity]] for the existence check, on [[PuduBridge]] for the send, and on the private preferences of the application. Consumers are [[PuduFence]], which reports region entries and leavings, and [[PuduJob]], which reports BG_TASK_FIRED.

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why keep the events rather than start the program when one is needed? **A:** The program runs inside the activity, and the system does not let a background receiver open one. A kept event reaches the program when it next starts, which is the most the platform allows.
- **Q:** Why one entry per kind and text? **A:** A region crossed many times only needs its last state. Keeping every crossing would give the program a long run of repeats of the same state, and the last entry already says where things stand.

## Referenced by

[[src/android/_MOC]] · [[PuduActivity]] · [[PuduBridge]] · [[PuduFence]] · [[PuduJob]]
