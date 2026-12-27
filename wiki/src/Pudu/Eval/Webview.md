---
type: module
path: "@root/src/Pudu/Eval/Webview.hs"
fidelity: Active
tags: [module, runtime, desktop, webview]
aliases: [Eval Webview]
---

# Eval Webview

## Purpose and interface

The evaluator's side of the WebView record channel: `sendWebview`, `pumpWebview`,
`drainWebviewEvents`, `webviewRequestBody` and `respondWebview` call [[Pudu Webview Header]] and turn
its statuses into `IoOutcome`s. A target without an adapter answers every call with the
unsupported message.

## Semantics

- Failures are messages with a stable leading tag the Pudu side classifies: `unsupported:`,
  `thread:`, `malformed:`, `unknown:`, `gone:`, `platform:`, `invalid:`. A refused `send` appends the
  adapter's own reason.
- A pump is cut into slices of at most 250 milliseconds, between which the thread is back in the
  runtime. An event ends a wait at once, so the slice bounds only how late an interrupt or a watched
  stop request is seen.
- Each send first calls [[Eval Collection]]'s `allocateSparingly`, so a program that shows a window
  holds a small allocation area per core from the next collection on.
- An events drain first asks for the size with no buffer; a negative answer is refused as `thread:` (or the tag its status carries) followed by `events could not be read`, and is never read as an empty queue.
- Byte drains measure first and copy second; a queue that grows between the two only lengthens the
  next drain, and the copy is retried once with the new size.

## Grill Log

- **Q:** Why 250 milliseconds rather than 16? **A:** A wait ends at the first event, so the slice
  matters only for interrupts and stop requests, which a quarter second still answers promptly. The
  old 16 millisecond slice woke a waiting thread about sixty times a second.
- **Q:** Why does a send shrink the allocation area? **A:** A program that shows a window waits for a
  person most of the time, and a large area is memory held and not used. See [[Eval Collection]].
- **Q:** Why no token store, as the framebuffer desktop has? **A:** The adapter holds a single
  process-wide host whose ids the program chooses; a store here would duplicate that registry and
  could disagree with it.
- **Q:** Safe or unsafe foreign calls? **A:** The pump waits, so it is safe; the rest return at once
  and are unsafe, as the framebuffer adapter's are.

## Dependencies and consumers

Called from [[Eval Effect]]; consumed by [[Std Desktop Webview]].

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[architecture/DESKTOP-WEBVIEW]]
