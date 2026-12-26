---
type: module
path: "@root/test-fixtures/desktop/Modules.pudu"
fidelity: Active
aliases: [Desktop Modules Fixture]
tags: [module, test, desktop]
---
# Desktop Modules Fixture

One check per contract of the desktop modules, printing each failure and a final tally: record
framing and its refusals; event decoding through the factory table, lower-cased headers, kept
unknown verbs; view creation order; derived TypeScript for records, recursive records and sums;
capability grants, scopes, deny precedence, views and origins; plugin admission, permission names,
bounded URL patterns and content rules; native menu records, refused duplicate and unnamed items,
surface frames and native events; asset resolution and refusals, serving, fallback and
methods; IPC dispatch for success, decode paths, handler failure, scope refusal, missing key,
foreign origin, malformed JSON, preflight and unknown commands; command names from bridge-spelled
URLs, from URLs with a query or fragment, from another host, and an asset path that names no command; generated TypeScript; event
records; bridge configuration; Ed25519 signatures and key files; and patches.

## Grill Log

- **Q:** Why check window, capability and routing behavior without a native display? **A:** Window argument refusal, capability scopes, deny precedence, event folding and per-window routing are decided by the module itself. A late event for a released view produces no frontend command, and that is checked the same way.
- **Q:** Why pin refusal words and the content-rule delta? **A:** Both refusal words must decode to their typed Refused errors, and an unknown word still decodes as a Platform refusal. The content-rule JSON fixes case-sensitive literal glob matching across native platforms, so its delta is inspected explicitly.
- **Q:** Why check the bridge URL forms one by one? **A:** The bridge's short spelling skips URL parsing, so a query, fragment, other host or asset path must still resolve as before. Each form is pinned, so a change to the fast path that alters one of them fails the tally.
- **Q:** Why exercise the OS integrations here? **A:** Tray, shortcut, system, window vibrancy and the IPC middleware and raw post are all reached by one check set, so a regression in any of them fails the same tally.

## Referenced by

[[Desktop Webview Gate]]