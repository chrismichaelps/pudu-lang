---
type: module
path: "@root/website/src/View/Playground.pudu"
fidelity: Active
tags: [website, playground, view]
aliases: [website View Playground]
---
# Website Playground View

Renders the workspace page: toolbar (Run, Format, Run natively when offered, Reset, Share, example picker, status, Help, Docs), the gutter, the painted layer beneath the text area, and the output pane. The form is rendered as the fallback of a `Std.Ui.Island` island named `playground`, hydrated eagerly, with `Island.microRuntime` beside it; every control works as a form without a script, and the island's JSON props (`run`, `assist`, `share`, `enabled`, `shareLimit`, `runMillis`) configure the script. An example's page is canonical; runs and shared programs are `noindex`.

**Run natively** is rendered only when the playground says native is offered ([[website Service Playground]]): it submits the form with the action `native` like any other control, works without a script, and a runner that cannot honour it answers a refusal in the output pane rather than running anything unisolated.

Resolved Grill Log: Reset is a link to the example's page, so it works without a script and the script restores the program in place.

## Grill Log

- **Q:** Does Reset work without a script? **A:** Yes; Reset is a link to the example's page, and the script restores the program in place.
- **Q:** Is the workspace rendered as an island? **A:** Yes; the form is the fallback of the playground island, hydrated eagerly.
- **Q/A (#1129):** the native control is server-rendered beside the others rather than injected by the script, so the no-script form fallback and the island share one control and one action name.

## Referenced by

[[website Site]]
