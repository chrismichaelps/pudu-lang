---
type: module
path: "@root/src/Pudu/Frontend/Parser/Expression.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.82
depth_status: DEEP
coupling: 3.0
interface_stability: 1.0
tags: [module, deep]
aliases: [Parser Expression]
---

# Parser Expression

## Purpose

Parse the admitted expression vocabulary — literals, names, blocks, `if`, `match`, `while`, `loop`, `for`, unary and binary operators, and the full postfix family — with centralized precedence and no dependency cycle on declaration parsing.

## Interface

### Signatures

```haskell
type BlockParser = Parser (Located Block)

parseExpression :: BlockParser -> Parser (Located Expression)
parseExpressionAt :: BlockParser -> Int -> Parser (Located Expression)
parseScrutinee :: BlockParser -> Parser (Located Expression)
```

### Governance

- The short function literal `|x| body` builds the same node `fn(x) => body` builds. A bar in
  **operand position** is never the operator nor a variant separator, which is what makes the
  spelling unambiguous where it is read. `||` is the literal that declares no parameters. A line
  beginning with a literal's bar starts a statement rather than continuing the line above — decided
  by the lookahead that tells a parameter list from an alternation — because a literal written as a
  block's result is where a literal most often goes, and reading it as a bitwise or reported an
  unresolved parameter name somewhere else entirely.

- A range is parsed as a form with **two optional ends** rather than through the binary operator
  table. Whether an end is written is decided by the token that follows, and only a token that could
  begin an expression is read as one, which is what lets `items[2..]` read the bracket as the range
  ending. A range does not chain: `1..2..3` names no value and is `E1062`, and `..=` with no end is
  `E1063`.

- `#{` is a prefix expression routed to [[Parser Expression Aggregate]]. A bare `#` is not an
  expression and reports the missing `{` at the parser boundary.
- Keyword `in` enters the binary table at comparison precedence. The `for` parser consumes its own
  separator before parsing the iterable, so the two readings do not compete. `in` does not create a
  line-leading continuation rule.

- A type-argument list and an index both open with `[`, and two things tell them apart: the closing
  bracket is followed by `(`, and the first token inside could begin a **type** — which for an
  identifier means it is capitalised, as [[grammar/pudu]] requires of every type name and forbids of
  every value name. So `handlersindex` reads an element and calls it while
  `convertUInt8` names a type, and neither reader has to think about it.
- What remains ambiguous is an index by a *capitalised constant* that is immediately called —
  `handlersDEFAULT` — which parentheses settle. Deciding by content alone was rejected: the
  naming rule separates `Int` from `index` but not a single-letter parameter `T` from a constant `N`.

- A prefix operator binds tighter than **every** binary one. Its operand was parsed at the
  multiplying level, which is *inside* that level, so `*a * *b` parsed as `*(a * (*b))` — a
  dereference of a product rather than a product of two dereferences. The threshold is named rather
  than written as a number, so a new operator cannot leave the prefix rule behind.

- `&-` and `&*` open an expression as a reference to a prefixed operand: `&-x` is a reference to `-x`, and `&*x` a reference to `*x`. The parser builds the inner prefix expression and then the reference. Between two operands the same spellings are the wrapping operators.

- An interpolated string is **sugar for concatenation**: `"a{x}b"` is `"a" + display(x) + "b"`.
  There is nothing a template means that concatenation does not, and a node of its own would make
  resolution, typing, and evaluation each carry a case for a construct with no new meaning.
- Each hole is rendered through `display` rather than `show`. A message being built wants a string's
  own content; the quotes an inspection adds would be wrong in every interpolated string that
  contains one.

- The future declaration parser injects its block parser, avoiding a module cycle.
- Prefix parses literals, single-segment names, parentheses/grouping, blocks, array literals `[a, b, c]`, `if`, and `!`/`-`/`&`/`&mut`/`~` unary forms.
- The postfix family is call, member, index, `?` failure propagation, and `.await`; every member of it binds tighter than every unary and binary operator, matching [[grammar/pudu]]'s precedence table.
- Binary precedence levels (tightest to loosest): multiplicative `* / % &* *|` (11); additive `+ - &+ &- +| -|` (10); shift `<< >>` (9); bitwise AND `&` (8); bitwise XOR `^` (7); bitwise OR `|` (6); range `.. ..=` (5); comparison `< <= > >= in` (4); equality `== !=` (3); `&&` (2); `||` (1); assignment `=` and the compound assignment forms (0, right-associative). Prefix operators bind above level 11 (`highestBinaryPrecedence = 11`). `equalityPrecedence` and `orderingPrecedence` name levels 3 and 4. Ranges and comparisons do not chain: `refuseChainedComparison` reports a second operator from the same comparison level on the same line as `E1076` and parsing continues left to right, so `a < b < c` is refused and `(a < b) == c` is not. Bitwise operators sit above comparisons, so `1 | 2 == 3` is `(1 | 2) == 3`.
- A loop may be prefixed by `@name`, which parses as part of that loop rather than as an expression of its own. The sigil is required: with bare names, `break outer` could equally name a label or carry the value of a binding called `outer`, and no amount of lookahead settles which.
- `comptime` followed by `for` opens a compile-time loop; any other `comptime` in expression position keeps its existing diagnostic, because `comptime` alone starts no expression.
- Both function literal spellings accept a `where` clause between the return type and the body, so a compile-time callback states its bounds the way any generic function does.
- `match` scrutinizes one expression and requires at least one `case` arm, reported as `E1051` when absent; an arm is `case pattern (if guard)? => (expression | block)` using [[Parser Pattern]]. `if let pattern = expression` preserves an `IfLetExpression` surface node while reusing that same pattern vocabulary; successful bindings scope only over its then block.
- `while`, `loop`, and `for` are expressions whose bodies are blocks; `for` binds a pattern before `in`. Their `()` value and the validity of `break`/`continue` inside them are semantic rules.
- Line breaks are significant to continuation, matching [[grammar/pudu]]: a binary operator with no prefix form may begin a continuation line, as may `.`, `?`, or `.await`; a postfix `(`/`[` and the binary/prefix spellings `-`, `&`, and `*` ordinarily begin a new statement. Continuation is decided from the token vocabulary and its preserved leading trivia, never indentation, so no synthetic terminator token is inserted.
- Binary parsing carries one internal fact: whether this expression has already consumed a line-leading binary continuation. If that fact is true and the next line begins with `-`, `&`, or `*`, the outer expression reports `E1055` once. At block scope it leaves the token unconsumed for ordinary statement recovery. Inside an enclosing expression construct it parses and discards the ambiguous prefix expression, then repeats under the shared budget while another line-leading `-`, `&`, or `*` follows, with further ambiguity reporting suppressed. Ordinary parsing therefore leaves the actual owner token—comma, closer, block opener, match arrow, or next arm—without guessing it from punctuation. That is the only ambiguous shape refused: it catches `1\n+ 2\n- 3` without guessing that an unrelated `*borrowed` or `while { ... }\n-1` was intended as a continuation.
- Assignment, plain and compound, is right-associative; every other admitted binary operator is left-associative, matching [[grammar/pudu]]. A compound spelling is read through `compoundOperators` in [[Token]] and built by [[Syntax Compound]] as the written-out assignment, not as a binary node.
- Calls admit empty arguments and one trailing comma; member access requires an identifier.
- Parentheses group one expression, and a comma makes the same syntax a tuple, mirroring the type grammar's `(T)` and `(T, U)`.
- An uppercase path directly followed by `{` builds a record. A field written without `:` takes the binding with the field's own name, mirroring the record pattern's shorthand.
- A record construction is withheld in the expression that precedes a block — an `if` or `while` condition, a `match` scrutinee, a `for` iterable — because `if READY { ... }` would otherwise be ambiguous with the block. Records are admitted again inside any bracketed context, so parentheses reinstate one.
- Every recursive prefix, nested `else if`, postfix, argument-list, and binary-tail descent uses [[Parser State]]'s shared budget.
- Argument parsing distinguishes a consumed closing delimiter from budget/progress exhaustion so one `E1099` does not cascade into a synthetic missing-`)` diagnostic.
- Unknown expression starts emit `E1040`; malformed `else` emits `E1042`; a `match` with no arms emits `E1051`; a label followed by anything but `loop`, `while`, or `for` emits `E1053` at the label, because the label is the part the reader can delete to make the program legal again; a mixed leading-operator chain emits `E1055` at the first prefix-capable operator that could silently terminate it; a syntactically irrefutable `if let` pattern emits `E1056` at that pattern.
- An interpolation holds one expression. Tokens left inside its braces after that expression emit `E1080` at the first of them; a `:` there gets a pointer to `Std.Fmt`. An expression that was already malformed is not reported again.
- Reserved keywords (`enum`, `struct`, `task`, `spawn`, `module`, `mut`) in expression position emit `E1041` with targeted guidance: `enum`/`struct` point to `type`, `task`/`spawn` point to `async fn` and `scope`, `module` explains it is file-only, and `mut` points to `var`. Recovery skips to the line boundary so one keyword produces one diagnostic instead of a cascade.

### Linkage

- **Requires:** [[Parser State]], [[Parser Pattern]], [[Parser Expression Recovery]], [[Token]], [[Syntax Tree]], [[grammar/pudu]].
- **Consumed by:** current [[Parser Binding]] and future declaration partitions.

## Algorithm

Use budgeted precedence climbing: parse prefix, apply postfix, then consume closed-vocabulary binary operators whose binding power meets the threshold; recursively parse the right operand with an associativity-adjusted minimum. The internal binary result carries whether any recursive band consumed a line-leading continuation, so only the outer entry diagnoses a later ambiguous prefix spelling and emits it once. Public block expressions preserve the ambiguous token; the injected parser used by enclosing constructs repeatedly parses and discards consecutive ambiguous prefix expressions, letting the normal grammar stop at its owner's token. `if`, `while`, `loop`, `for`, and `match` parse through that capability; `match` loops `case` arms until `}` with required token progress.

## Negative Logic (Prohibited Paths)

- No statement/declaration parsing, raw-text symbol construction, semantic operator lookup, semicolon ownership, synthesized terminator tokens, or recursion without budget.

## Edge Cases

- Empty call lists and trailing commas are valid; missing operands preserve closing delimiters and yield one invalid node/diagnostic; parenthesized expressions preserve merged spans.
- Line sensitivity applies inside grouping and argument lists as well. A bare `(a` followed by line-initial `- b` stops the operand and reports the missing `)`, while `(a\n+ b\n- c)` reports only `E1055` because the grouped expression had already established a leading-operator chain and recovery advances to the present `)`. Its help distinguishes block scope, where parentheses can start a separate statement, from an enclosing expression, where the enclosing form must be rewritten to remove the ambiguous adjacency. Closing delimiters, commas, and `else` are matched regardless of line position because none of them can begin a statement.

## Depth

DEPTH 0.82 (DEEP). It hides precedence, postfix chaining, recursion safety, span construction, and expression recovery behind two operations.

## Grill Log

- **Q:** Give membership its own precedence band? **A:** No. _Rationale:_ membership is a predicate
  beside ordering predicates; placing it in the comparison band makes `x in values == expected`
  group like every other comparison followed by equality. _Rejected:_ equality precedence; a new
  otherwise-empty band.
- **Q:** Can `in` at the start of a line continue an expression? **A:** No. _Rationale:_ it is also
  structural vocabulary in loop heads, and Pudu's line-continuation policy is intentionally based
  on symbolic operators. _Rejected:_ a keyword-only line-leading exception.

- **Q:** Avoid module cycle how? **A:** Accept block parsing as an explicit capability parameter. _Rationale:_ Expression owns expression mechanics while Declaration owns recursive block statements. _Rejected:_ `hs-boot`; monolithic parser file.
- **Q:** Pratt or precedence climbing? **A:** Precedence climbing with explicit prefix/postfix functions. _Rationale:_ small operator grammar and direct diagnostics. _Rejected:_ scattered precedence functions.
- **Q:** How are symbols classified? **A:** Match `SymbolKind` constructors and render through `symbolText`. _Rationale:_ the lexer vocabulary remains the single exhaustive punctuation authority. _Rejected:_ raw `Text` token construction.
- **Q:** How are hostile flat chains bounded? **A:** Charge recursive postfix, argument, and binary continuation steps to the same 512-level parser budget. _Rationale:_ flat attacker input must not exhaust the host stack. _Rejected:_ guarding only parenthesized recursion.
- **Q:** How does budget exhaustion avoid delimiter cascades? **A:** Argument parsing returns explicit completion evidence and checks token progress. _Rationale:_ an `E1099` at an unconsumed argument must not be misreported as a missing close. _Rejected:_ unconditional `expectSymbol` after exhausted descent.

- **Q:** How are statement boundaries expressed without semicolons? **A:** Continue through line-leading binary operators that cannot be prefixes and through `.`/`?`/`.await`; keep `-`/`&`/`*` as statement starts unless a preceding line-leading binary operator already established a chain, in which case report `E1055`. _Rationale:_ [[grammar/pudu]] delimits statements by newlines and braces; ordinary unary statements remain legal, naturally wrapped chains work, and a mixed chain cannot silently change value. _Rejected:_ semicolon insertion into the token stream, which breaks losslessness; unconditional greedy continuation, which changes existing programs; reporting every prefix-capable line after an expression, which falsely rejects unrelated `*borrowed` and brace-terminated control expressions; indentation heuristics, which make formatting semantic.
- **Q:** How does `E1055` avoid an owner-token cascade? **A:** Preserve its token when a block can recover it as a statement; inside an enclosing expression construct, parse and discard the ambiguous prefix expression with repeat reporting disabled. _Rationale:_ the expression grammar itself knows whether the owner follows at `)`, `{`, `=>`, `case`, or `}`, including when those spellings occur inside a nested expression. _Rejected:_ always preserving it, which invents a missing owner token; always consuming it, which erases a block-level unary statement; raw punctuation scanning, which mistakes a nested lambda arrow or record brace for the owner's boundary.

- **Q:** How is `Name {` told apart from a block? **A:** By position: a record construction is not admitted where a block may follow, and parentheses reinstate it. _Rationale:_ `if READY { ... }` is genuinely ambiguous, and a lookahead cannot resolve it because `{ value }` is both a plausible block and a plausible record shorthand. _Rejected:_ lookahead heuristics; requiring a keyword before every record; dropping the shorthand.

- **Q:** Should `a < b < c` chain, or be read left to right without comment? **A:** Refuse it. _Rationale:_ a chain would define a range check the language does not have, and a silent left-to-right reading would compare a `Bool` with an integer, which fails far from the spelling that caused it. The refusal is parse-time, `E1076`, and its help names the `&&` join and the parenthesized form. Bitwise operators move above the comparisons for the same reason a bit test reads as an operand: `1 | 2 == 3` is `(1 | 2) == 3`. _Rejected:_ chained comparison semantics; silent left association; keeping `|` below equality, which forced a parenthesis around every bit test.

- **Q:** Split the `&-` and `&*` token in the lexer or read it in the parser? **A:** In the parser; only it knows whether an operand came before. _Rejected:_ a lexer rule on surrounding spaces, which would make `a &-b` and `a &- b` differ.

## Variants

- Match/loop/await/range nodes extend prefix/postfix tables in their semantic slices.

## Referenced by

[[src/Pudu/Frontend/Parser/_MOC]] · [[Parser State]] · [[Parser Binding]] · [[Token]] · [[Syntax Tree]] · [[Frontend]]

## Interpolation hole spans (#950)

A hole `{x}` becomes `display(x)`. The `display` call and its callee take the
brace-inclusive span from `enclosingSpan`; the hole's expression keeps the
span of the text between the braces. Each node then has its own span, so the
checker's one-type-per-span table holds the hole's own type and native
lowering that reads a type by span, such as a module constant, sees it.

Resolved Grill Log: widen the wrapper instead of relabelling the inner
expression, so diagnostics inside the hole keep pointing at what was
written; a failure of the wrapper itself points at the braces.

## Targeted guidance for unsupported familiar syntax

`parseOperatorTail` recognises two common mistakes from other notations and emits
`E1040` with concrete Pudu replacements instead of generic operator or
two-statements-on-one-line cascades. Compound assignment is an operator in Pudu and is not refused:

- Adjacent postfix `++` and `--` (requiring no intervening trivia so `a - -b`
  stays valid subtraction of a negated value) point to `x += 1` / `x -= 1`.
- Arrow-function `=>` following an expression outside a `match` arm guard
  (gated by `inMatchGuard` in [[Parser State]]) points to `|x| ...` or
  `fn(x) => ...`.

Resolved Grill Log: check `null (tokenLeadingTrivia second)` on `--` so valid
`a - -b` is never misclassified as postfix decrement; gate `=>` on
`inMatchGuard` so `case v if guard => body` is unaffected.
