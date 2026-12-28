---
type: module
path: "@root/lib/Std/App/Reload.pudu"
fidelity: Active
tags: [stdlib, application, reload]
aliases: [Std App Reload]
---
# Std App Reload

## Purpose and interface

Automatic page refresh for watched application hosting. `forGeneration` returns no middleware
for an absent or nonpositive generation; a positive generation obtains a fresh random revision.
`watched` reads the watcher generation once at startup. `middleware` validates an explicit revision
and builds the pure request transformation used by exact fixtures. No package wiring is required.

`problem` returns the text of the file that `PUDU_WATCH_PROBLEM` names: what keeps the sources from
starting, as the compiler says it, and the empty string when they compile or nothing watches. The
revision answer carries it after its first line, so a page learns of a mistake on its next poll.

## Algorithm and invariants

Reserve `/_pudu/reload` and `/_pudu/reload.js` only while enabled. GET and HEAD serve an opaque
revision or the same-origin script; other methods receive 405 with Allow. Responses prohibit caching.
The script polls sequentially, pauses while hidden, bounds each request and retries during restart.
Only a successful changed revision triggers refresh. The answer names no settings. Its only other text
is the watcher's problem report, which can name source files and carries compiler messages; that text
is shown as plain text in a panel over the page, never parsed as markup. The panel is removed once the
report is empty, and the page keeps polling while it shows the report.
Script media types come from [[Std Mime]] rather than a second extension registry.

Append an external script to successful GET text HTML responses. Require an uncompressed response,
no binary override and no range framing. Discard invalidated validators, cache/framing headers and
recompute exact UTF-8 length. Preserve other headers, including the existing security policy.
Non-HTML, unsuccessful, binary, compressed, ranged and HEAD responses remain untouched. A body written while
it is sent ([[Std Http Server Flow]]) is not given the script either.
Policies that deliberately prohibit same-origin scripts also prohibit refresh.

## Resolved Grill Log

- **Q:** Require authors to register refresh routes? **A:** No; App.run enables this internally.
- **Q:** Reuse a watcher count as the complete revision? **A:** No; a fresh random revision also
  detects restarting the watcher itself. Entropy failure refuses startup before stages open.
- **Q:** Broaden the security policy for development? **A:** No; use an external same-origin script.
- **Q:** Promise preserved process state? **A:** No; the watcher recreates the process.

## Grill Log

- **Q:** Does a nonpositive or absent generation enable reload?
  **A:** No. `forGeneration` returns no middleware, so reserved routes are not claimed when reload is off.
- **Q:** Does a supervisor restart keep the revision?
  **A:** No. A positive watched generation receives a fresh revision even when its supervisor restarted.
- **Q:** Why does the problem travel in the revision answer rather than on its own route?
  **A:** The page already polls that answer, so a mistake reaches the page within one poll and no
  second request is needed. The revision line still decides whether the page reloads; the problem
  only changes the panel.
- **Q:** Why is the problem text shown as text? **A:** Compiler messages quote source text, so they
  may contain characters that would be read as markup.

## Referenced by

[[Std App]] · [[Uses App Reload]] · [[src/Std/_MOC]]
