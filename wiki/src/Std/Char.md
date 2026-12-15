---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Char.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, char, text]
aliases: [Std Char]
---

# Std Char

## Purpose and interface

Classification and conversion of single characters. Every predicate and conversion answers for
ASCII only.

- Classes: `isDigit`, `isLetter`, `isAlphanumeric`, `isWhitespace`, `isLower`, `isUpper`,
  `isHexDigit`, `isOctDigit`, `isPunctuation`, `isPrintable`, `isControl`, `isAscii`, `isLatin1`,
  `isSymbol`, `isSeparator`, `isIdentifier`.
- Conversions: `toUpper`, `toLower`, `toTitle`, `toDigit`, `toHexDigit`, `fromDigit`, `fromCode`.
- Helpers: `ord`, `toText`, `equalsIgnoreCase`, `isAsciiUpper`, `isAsciiLower`, `isNumber`.

Digit and hex conversions answer `Option`, so a non-digit cannot be read as zero.

## Grill Log

- **Q:** Why is `isWhitespace` limited to four characters?
  **A:** Recognising every Unicode space needs a table this module does not carry, and claiming a
  wider set without one would be wrong. The set is space, tab, carriage return and newline.
- **Q:** Why does `toDigit` return `Option` rather than a sentinel number?
  **A:** A sentinel would be read as the digit it names. Absence is kept distinct from the value zero.

## Referenced by

[[Standard Library]]
