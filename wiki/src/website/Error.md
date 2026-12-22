---
type: module
path: "@root/website/src/Error.pudu"
fidelity: Active
tags: [website, error]
aliases: [website Error]
---
# Website Error

Defines startup, catalogue, package snapshot, and documentation failures and turns them into concise operator-facing
text without exposing catalogue contents or environment values. `DocsUnreadable(path)` names the
documentation directory or page that could not be read. `DocsAddressTaken(Str)` names the address that two documentation files share.

Resolved Grill Log: preserve the failed setting or path name, never its secret value.

`SettingsInvalid` lists every wrong setting; `ApplicationInvalid` says the application's mediator
could not be built, which is a defect and stops startup.

## Grill Log

- **Q:** Can an error message expose a secret value? **A:** No; it names the failed setting or path but never its value, and it never lists catalogue contents.
- **Q:** Does an invalid application stop startup? **A:** Yes; ApplicationInvalid means the mediator could not be built, which is a defect.

## Referenced by

[[website Site]]
