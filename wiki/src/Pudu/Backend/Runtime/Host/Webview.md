---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/Webview.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Webview]
---

# Native Host Webview

Emits the five web view host calls for a native program: send, pump, events,
body and respond. It also selects the packaged macOS adapter sources with the
web view source marker. The adapter is the one the interpreter links, so both
engines share one implementation of windows and views. This module carries
bytes across and turns statuses into outcomes. Each failure keeps its leading
tag (`invalid: `, `thread: `, `malformed: `, `unknown: `, `gone: `,
`unsupported: `, `platform: `), which the library classifies.

The adapter keeps one process-wide host, so there is no registry here and
nothing to tear down in this module. A platform without a staged adapter
answers `unsupported: no WebView adapter is built for this platform`, as the
interpreter does there.

The events call is measured first with no buffer. A negative answer is refused with its status tag and `events could not be read`, so a call made away from the main thread fails with `thread: ` rather than returning an empty list. The interpreter refuses in the same way.

A pump gives up the run gate while the platform loop waits. The wait runs in
slices of 100 ms, between which the pump looks for a stop request. An event
ends the wait at once, so the slice bounds only how late a stop is noticed.

## Grill Log

- **Q:** Why is the slice 100 ms and not 16 ms? **A:** An idle program woke about sixty times a second. Events end the wait themselves, so only a stop request waits for the slice, and a longer slice costs nothing a user can see.
- **Q:** Are durations and statuses refused before the platform is consulted? **A:** Yes, with the interpreter's words. Only valid arguments reach the platform.
- **Q:** Why measure once and refuse on a negative answer instead of treating it as empty? **A:** Resolved 2026-12-24. A negative status is a refusal, such as `thread: ` away from the main thread, and not an empty queue. Treating it as empty would report that no events arrived when none could be read, so a program would act as if nothing had happened.
- **Q:** Why are events measured and then copied at most twice? **A:** Bytes queued between the two calls make the copy refuse. The second attempt measures again, so a queue that grows between the calls is answered by its new size.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Native Host Desktop]] · [[Native Host Runtime]] · [[architecture/DESKTOP-WEBVIEW]]
