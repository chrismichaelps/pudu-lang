---
type: module
path: "@root/test/Pudu/Cli/UsageSpec.hs"
fidelity: Active
aliases: [CLI Usage Tests]
---
# CLI Usage Tests

## Purpose and interface

Export usageProperties. Verify that the table in [[CLI Usage]] drives both the help screen and the
per-command help. Properties: every command the table names has help; the help screen shows every
form the table lists; a close misspelling of a command suggests that command, and a distant word
suggests nothing; an argument starting with `-` is reported as an unknown option, and a file path is
not. Each property asserts the rendered text literally, so a renderer that reads a different text
source cannot pass.

## Grill Log

- **Q:** Check the help screen against the table or against a fixed snapshot? **A:** Against the table. A snapshot would hide a form added to the table but missing from the screen.
- **Q:** Include a distance limit for suggestions? **A:** Yes. A word far from every command must print no suggestion, so the message stays a plain report.

## Dependencies and consumers

[[CLI Usage]] · [[Pudu CLI Banner]] · [[Repository Test Runner]]

## Referenced by

[[src/_MOC]] · [[Pudu CLI]]
