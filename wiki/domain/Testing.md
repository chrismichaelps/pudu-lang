---
type: domain
tags: [domain]
aliases: [Testing, Executable Fixture]
---

# Testing

- **Definition:** Checks of Pudu behaviour expressed as executable fixtures, whose `main` returns held assertions, and as specs that run those programs or compiler stages and compare the observable result.
- **Not:** A snapshot that is accepted without inspecting its semantic change, or a claim of formal guarantee beyond the evidence the spec produces.
- **Invariant:** A fixture or spec passes only when every held assertion evaluates to its expected value, and a failing check is reported rather than suppressed.

## Referenced by

[[architecture/DELIVERY]] · [[Execution Result]]
