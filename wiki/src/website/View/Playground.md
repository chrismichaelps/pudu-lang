---
type: module
path: "@root/website/src/View/Playground.pudu"
fidelity: Active
tags: [website, playground, view]
aliases: [website View Playground]
---
# Website Playground View

Renders the playground page, a workspace with no footer. Its form is the fallback of the `playground` island,
hydrated eagerly, with `Island.microRuntime` beside it. Every control works as a form without a script. The
island's props (`run`, `assist`, `share`, `enabled`, `shareLimit`, `runMillis`) configure the script.

The toolbar, from left to right, holds: the example picker with its Open button; a program arguments field; an
Editor settings button; a status line; Reset; Copy link; Share code; Run, with Format and Run natively where the
runner offers them; Help; and Docs. Copy link and Editor settings are script controls and are hidden without a
script.

The output panel is part of the page but holds nothing until a run has an outcome. Its content is written into
the panel when a run, a format or a refusal returns, and the panel is hidden while empty. It has a Close control.
Standard output and standard error are separate preformatted blocks; a run with no output says so.

Help is a floating disclosure in the toolbar that lists the controls, the completion keys and the run limits.

The settings dialog holds two controls the script keeps in the reader's browser: a line numbers checkbox and a
text size select with the sizes 13, 14, 16, 18 and 20 pixels. A Reset to default button sits beside its title.

The share dialog offers the program as a Link or as Markdown, toggled by two buttons with `aria-pressed`, with a
read-only text field, a Copy button and a note. A shared page shows its link in a read-only field, or a note
when the link is longer than `SHARE_LINK_LIMIT`. The share link carries the program and its arguments.

An example's page is canonical and indexed, except the first example, which is canonical at `/playground`. A run,
a shared program or an edited program is a page about one reader's program: it names the playground as canonical
and asks not to be indexed.

## Interface

| Item | Purpose |
| --- | --- |
| `PAGE_PATH`, `SHARED_PATH`, `OPEN_PATH` | the playground, shared and open addresses |
| `RUN_API_PATH`, `ASSIST_API_PATH` | the run and editor-assist API addresses |
| `SHARE_LINK_LIMIT` | the longest share link, in bytes |
| `TEXT_SIZES` | the text sizes the settings offer |
| `Screen` | the program shown, its arguments, its example, its outcome, and whether it is shared |
| `page` | the playground page for a screen |
| `lineNumbers` | the gutter text for a program |
| `statusClass` | the class naming how an outcome reads |

## Invariants

- Reset is a link to the example's page, or to `/playground`, so it works without a script.
- Run, Format, Share code and Run natively submit the form with the action they name.
- Run natively is refused by any runner that cannot isolate a native program; the refusal shows in the output panel.
- The source area takes at most the configured source bytes.
- The output panel holds nothing and stays hidden until an outcome is written into it.

## Grill Log

- **Q:** Does Reset work without a script? **A:** Yes. Reset links to the example's page, and the script
  restores the program in place.
- **Q:** Keep the output beside the editor? **A:** No, beneath it. _Rationale:_ a run's text is read after the
  program, and the panel opens only when there is something to read. _Rejected:_ a second column.
- **Q:** Offer the share link alone? **A:** No; also as Markdown, for a reader who pastes into a document. _Rejected:_ a link only.

Resolved Grill Log: every control is server-rendered and works as a form; the script adds the editor, the
settings, the share choices and the output on the same elements.

## Referenced by

[[website Site]] · [[website View Layout]] · [[website Service Playground]] · [[website View Home Try]] · [[website public styles]]
