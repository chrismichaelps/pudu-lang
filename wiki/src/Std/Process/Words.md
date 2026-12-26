---
type: module
path: "@root/lib/Std/Process/Words.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, process]
aliases: [Std Process Words]
---

# Std Process Words

## Purpose and interface

Write words as one command line and read a command line back into words, under POSIX quoting rules.

- `type Problem = UnclosedQuote(Char) | EndsInBackslash`.
- `quote(word) -> Str`, one word written so that a POSIX shell reads back exactly that word.
- `join(words: &Array[Str]) -> Str`, a command line of the words, each quoted when it has to be.
- `split(line) -> Result[Array[Str], Problem]`, the words of a line.
- `explain(problem: &Problem) -> Str`, a sentence saying what is wrong with a line.

## Semantics

- A word made only of letters, digits and `_ @ % + : , . / -` is written as it is. Every other word, the
  empty word included, is written inside single quotes, and each single quote inside it is written `'\''`.
- Blanks (space, tab, carriage return, newline) separate words outside quotes.
- Inside single quotes every character is kept.
- Inside double quotes a backslash before `$`, a backquote, `"`, `\` or a newline is removed with the
  backslash kept out of the word; a backslash before any other character is kept with it.
- Outside quotes a backslash keeps the next character. A backslash before a newline removes both.
- A line that ends in a backslash, or a quote that is never closed, is refused with the problem named.
- Nothing is expanded or run. `$HOME`, `*`, `|`, `;` and `#` are ordinary characters.
- `split(join(words))` answers `words` for every array of words, including empty words and words with newlines.

## Examples

```
Words.split("cp 'my file' /tmp")  // Ok(["cp", "my file", "/tmp"])
Words.split("say \"hi")           // Err(UnclosedQuote('"'))
Words.quote("it's here")          // "'it'\\''s here'"
```

## Grill Log

- **Q:** Expand variables and wildcards as a shell does? **A:** No. _Rationale:_ the line is data the caller
  holds, and expanding `$HOME` or `*` makes its meaning depend on the environment it is read in.
  _Rejected:_ following the full shell grammar.
- **Q:** Is a line the preferred way to run a program? **A:** No. Running a program with an array of
  arguments needs no quoting and stays the preferred way. A line is for text a person stores or shows.
  _Rejected:_ building command strings to run programs.
- **Q:** Quote with double quotes? **A:** No, single quotes. _Rationale:_ nothing inside single quotes is special,
  so one rule covers every word. _Rejected:_ backslash escapes inside double quotes, which leave `$` and
  backquote live.
- **Q:** Quote command lines for Windows as well? **A:** No, this module holds POSIX rules only. _Rationale:_
  the two systems read quotes and backslashes differently, and one function for both would be wrong for each.
  _Rejected:_ one function that chooses the rules by platform.

## Referenced by

[[src/Std/_MOC]] · [[Std Process]] · [[Uses Process Words All]]
