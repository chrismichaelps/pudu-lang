---
type: module
path: "@root/website/src/Error.pudu"
fidelity: Active
tags: [website, error]
aliases: [website Error]
---
# Website Error

Defines the `SiteError` union and `explain`, which turns each case into one operator-facing line.
The cases cover:

| Group | Cases |
| --- | --- |
| Settings | `SettingsInvalid` (lists every wrong setting) |
| API catalogue | `CatalogueUnreadable`, `CatalogueInvalid`, `CatalogueEmpty` |
| Packages | `PackagesInvalid` |
| Documentation and documents | `DocsUnreadable`, `DocumentUnreadable`, `ArticlesInvalid` (lists the findings) |
| Blog | `PostsUnreadable` (the directory or a file), `PostInvalid` (names the file and the entry) |
| Releases | `ReleasesUnreadable`, `ReleaseNotesUnreadable`, `ReleasesInvalid`, `ReleasesEmpty` |
| Playground | `ExamplesUnreadable`, `PlaygroundMisconfigured` |
| Startup | `ListenFailed`, `ApplicationInvalid` |

Each message names the failed path, version, or setting and never its value. `ApplicationInvalid`
means the application's mediator could not be built, which is a defect and stops startup.

Resolved Grill Log: preserve the failed setting or path name, never its secret value.

Added in the video lessons work: `LessonsUnreadable`, when the lessons directory or the recordings document cannot be read, and `LessonInvalid`, when a lesson or the document is not complete. Both stop the site from starting and name the file or path concerned.

## Grill Log

- **Q:** Can an error message expose a secret value? **A:** No; it names the failed setting or path but never its value, and it never lists catalogue contents.
- **Q:** Does an invalid application stop startup? **A:** Yes; `ApplicationInvalid` means the mediator could not be built, which is a defect.

## Referenced by

[[website Site]]
