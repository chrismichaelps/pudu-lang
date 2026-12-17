---
type: module
path: "@root/test/Pudu/Frontend/ParserExpression/PrecedenceSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, expression, precedence]
aliases: [Parser Expression Precedence Spec]
---

# Parser Expression Precedence Spec

## Purpose and interface

Tests for binary operator precedence, associativity, and line-leading continuation. The spec checks that:

- assignment is right-associative, subtraction and the other binary bands are left-associative
- membership binds tighter than equality, and a comparison binds looser than membership
- every operator in the closed binary vocabulary parses into a binary node
- each precedence band binds tighter than the band after it, in the order multiplicative, additive, shift, `&`, `^`, `|`, comparison, equality, `&&`, `||`, and each chaining band is left-associative
- bitwise operators bind tighter than comparisons and equality, so `1 | 2 == 3` is `(1 | 2) == 3`, and `|` binds looser than `^` and `&`
- logical `&&` and `||` bind looser than every bitwise operator, so `a || b | c` is `a || (b | c)`
- five comparison chains, such as `a < b < c`, `a == b == c` and `a < b in c`, are refused with E1076 at the second operator, whose help names the `&&` join and parenthesization; a parenthesized or `&&`-joined comparison parses
- a prefix operator binds tighter than every binary operator, and looser than every postfix form
- an operator that cannot begin an expression, such as `+` or `==`, continues the line above whatever
  the indentation; a trailing operator continues onto the next line
- a line beginning with `-`, `&`, `*`, `..`, or `..=` is left for the next statement, and a chain that mixes
  these spellings is refused once with E1055, with help naming the explicit spellings

Exports `precedenceProperties` and the named precedence tests.

## Grill Log

- **Q:** Why does indentation not decide whether a line continues? **A:** Continuation is decided by the
  operator alone. An indented line and an unindented one parse to the same tree, so formatting cannot change
  what a program means.
- **Q:** Why are assignment and membership given explicit cases? **A:** Those two levels do not follow the
  usual arithmetic pattern, so a table of one-operator-per-band would not catch a regression in them.
- **Q:** Why are comparison chains tested as a refusal rather than as a left-to-right parse? **A:** A chain has no meaning in the language, so the test pins the diagnostic and its offset at the second operator, and the joined form is the one that must keep parsing. _Rationale:_ a parse that succeeded silently would let `a < b < c` reach the checker as a comparison of a `Bool` with an integer.

## Referenced by

[[00-INDEX]]
