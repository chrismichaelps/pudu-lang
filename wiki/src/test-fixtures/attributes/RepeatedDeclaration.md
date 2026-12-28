---
type: module
path: "@root/test-fixtures/attributes/RepeatedDeclaration.pudu"
fidelity: Active
aliases: [Repeated Declaration Fixture]
tags: [module, test, attributes]
---
# Repeated Declaration Fixture

Declares `tag` twice in one module, once taking text and once taking an integer. Formation refuses the later declaration with `E3106`; the earlier parameters (`Str`) stand.

```pudu
module RepeatedDeclaration

attribute tag(Str)

/// One module declares a name once.
attribute tag(Int)

export fn main() -> Int { 0 }
```

Expected: Expected: one `E3106` diagnostic at the later `attribute tag(Int)` declaration.

## Grill Log

- **Q:** Why refuse a second declaration here when two modules may declare one name? **A:** Within one module a name has one meaning, so the second declaration is a mistake in that module. Across modules each declaration stays in its own module.


## Referenced by

[[Type Formation]] · [[Type Check Attribute]] · [[Program Attribute Spec]]
