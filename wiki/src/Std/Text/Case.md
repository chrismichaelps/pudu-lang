---
type: module
path: "@root/lib/Std/Text/Case.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, text]
aliases: [Std Text Case]
---

# Std Text Case

## Purpose and interface

Split a name into words and join the words in a named case.

- `words(name) -> Array[Str]`, the words of a name, as written.
- `camel(name)`, `userId`: the first word small, every later word capitalized.
- `pascal(name)`, `UserId`: every word capitalized.
- `snake(name)`, `user_id`: small letters joined by `_`.
- `kebab(name)`, `user-id`: small letters joined by `-`.
- `constant(name)`, `USER_ID`: capitals joined by `_`.
- `title(name)`, `User Id`: every word capitalized, joined by a space.

## Semantics

- Any character that is not a letter or a digit separates words. Runs of separators make no empty words.
- A capital after a small letter or a digit begins a word.
- A run of capitals is one word. When a small letter follows the run, the last capital of the run begins the
  next word, so `parseHTTPUrl2` splits as `parse`, `HTTP`, `Url2`.
- Digits stay with the word before them. A digit is not a capital and never begins a word.
- A character beyond ASCII is part of a word. It is a capital when it has a small form and a small letter
  otherwise.
- The empty name has no words, and every join of it is the empty text.
- Capitalizing a word makes its first character a capital and every other character small, so `HTTP`
  becomes `Http` in `pascal` and `camel`.

## Examples

```
Case.words("parseHTTPUrl2")  // ["parse", "HTTP", "Url2"]
Case.words("user_id-now")    // ["user", "id", "now"]
Case.pascal("parseHTTPUrl2") // "ParseHttpUrl2"
```

## Grill Log

- **Q:** Should a run of capitals split into single letters? **A:** No, a run is one word. _Rationale:_ acronyms
  such as `HTTP`, `URL` and `ID` are words in the names people write, and splitting each letter would turn
  `HTTPServer` into seven words. _Rejected:_ a split at every capital.
- **Q:** Where does a run of capitals end when a small letter follows it? **A:** Before its last capital.
  _Rationale:_ `HTTPServer` reads as `HTTP` and `Server`, the last capital belonging to the word that follows.
  _Rejected:_ ending the run at the first small letter, which would give `HTTPS` and `erver`.
- **Q:** Do digits start a new word? **A:** Only a capital after a digit does. _Rationale:_ `Url2` and `v2` are
  one word with its number, and `v2Beta` still splits before `Beta`. _Rejected:_ a word for each digit run.
- **Q:** Rename the fields of a record at compile time from these names? **A:** Not in this module. _Rationale:_
  renaming record fields is a separate contract over the compile-time descriptors. This module only changes
  text. _Rejected:_ a second copy of the splitting rules inside the descriptor code.

## Referenced by

[[src/Std/_MOC]] · [[Std Text]] · [[Uses Text Case All]]
