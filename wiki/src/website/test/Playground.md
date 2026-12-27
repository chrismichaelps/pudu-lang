---
type: module
path: "@root/website/src/Test/Playground.pudu"
fidelity: Active
tags: [website, playground, test]
aliases: [website playground suite]
---
# Website Playground Suite

The playground's own suite: what `accept` takes and refuses (comments, browser line breaks, module paths, the size bound, a module name that cannot leave its directory), what the wire carries (outcomes, refusals, requests round-tripped through encode and decode), what the admission gates and the remembering runner do, and what the workspace page renders (the opening example, its canonical address, the menu, the modules the script preloads).

Program arguments are asserted at four points: `argumentsOf` splits at spaces outside double quotes and keeps an open quote to the end of the line, `acceptWith` refuses a line over 1000 characters, a request carries the line in its `arguments` field, and a program run in the sandbox receives the words as its arguments. The runtime takes no option from a program's arguments, because `--RTS` precedes them.

The suite holds 91 assertions.

Native runs are asserted at the guards that make them safe: the sandbox refuses a `Native` submission wherever programs are not isolated with bubblewrap, the offer reaches the page only when configuration says so, and a wrong `PUDU_PLAYGROUND_NATIVE` fails startup beside the other wrong settings. A real bubblewrap native run is exercised by the runner image, not faked here.

Resolved Grill Log (#1129): the native guard is asserted on the sandbox rather than by executing a native build in the suite, because the suite runs on hosts without bubblewrap and a test that cannot run everywhere is a test that stops being run.

## Grill Log

- **Q:** Why does a failed preparation answer `-1`? **A:** `pudu test` reads a positive answer as the number of checks that held, so any positive status would report a suite that checked nothing as passing.
