---
type: module
path: "@root/test/native/WebviewIdle.c"
fidelity: Active
aliases: [Webview Idle Harness, Webview Idle]
tags: [module, test, desktop, webview, runtime]
---
# Webview Idle Harness

Links with whichever adapter is linked into it and checks idling through the record channel only. It
opens a 480 by 320 window holding one view. The view's page runs an interval timer every 10 ms, which
busy-waits 2 ms, and an animation frame loop, and counts both in `window.timers` and `window.frames_`.
The harness reads the two counts by evaluation at the start and end of each 3 second measurement,
after a 2 second settle.

It measures five states in order: shown, hidden, shown again, minimised and restored. Each state is
printed as its timer and frame counts. Then it asks for `keep-active`. If the adapter answers
Unsupported, it prints that the feature is not provided and exits with the result of the checks so
far, which is the Linux case. Otherwise it measures a hidden window with the flag set, releases the
flag, and measures a hidden window again.

Checks require a shown page to run more than one eighth of its shown timers; a hidden or minimised page
to run no more than one eighth of them and at most one frame; a shown-again page to run more than one
eighth; and a hidden window with the flag to run more than one eighth. After release it requires a
hidden window to idle again. Any failed check makes the process exit non-zero.

CI builds it on macOS with the WebKit adapter, on Ubuntu 24.04 with WebKitGTK under a virtual display
and an Openbox window manager, and on Windows with the WebView2 adapter, in the desktop webview
workflow ([[Desktop Webview CI]]).

## Grill Log

- **Q:** Why count timers and frames inside the page and not measure CPU time? **A:** Idling shows as
  fewer callbacks the page itself runs, which is what a person sees, and it is readable through the
  same evaluation channel on all three adapters.
- **Q:** Why one eighth as the threshold? **A:** A page that idles still runs an occasional timer and
  frame; an eighth of the shown count separates that from a running page with a wide margin on the
  measured 253 timers and 182 frames.
- **Q:** Why does Linux exit with the checks so far rather than fail? **A:** Linux cannot keep a hidden
  page running, so the keep-active measurements do not apply there; the other checks still run and
  count.

## Referenced by

[[src/test/_MOC]] · [[Desktop Webview CI]] · [[Webview Drive Harness]] · [[pudu-webview-gtk-window]]
