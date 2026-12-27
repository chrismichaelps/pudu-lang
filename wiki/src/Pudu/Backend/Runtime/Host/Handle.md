---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/Handle.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Handles]
---
# Native Host Handles

Export the family's runtime parts and their prerequisites.

Open files behind their tokens: readers, writers and appenders, chunked reads and writes, flushing and closing.

## Seeking readers

The host runtime adds `host_seek_reader`, which moves a reader to a byte position counted from the start of its file. It refuses a negative position, a closed handle and a handle opened for writing. A position past the end is accepted.

## Grill Log

- **Q:** Does token numbering restart when the table empties? **A:** No. Numbering goes on, and a rebuilt table is sized for the next token rather than a fixed first size.

A token names a slot; a closed or unknown token refuses with the interpreter's words.
The table goes with its last open handle while the numbering goes on, so a
table made again is sized to hold the next token, not a fixed first size.
- **Q:** Does a seek past the end of a file fail? **A:** No. The position is accepted, and the next read finds the end.

## Referenced by

[[Native Host Runtime]] · [[Native Host Services]]

## Files that are not regular

A file that is not a regular file, such as a named pipe, is opened, read and written with the run
gate free. `busy` counts such calls. The last of them closes a handle that was closed while in use.
