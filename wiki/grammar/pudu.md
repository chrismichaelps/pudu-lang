---
type: grammar
language: Pudu
version: "0.1 semantics draft"
tags: [grammar]
aliases: [Grammar — Pudu, Pudu Grammar]
---

# Grammar — Pudu

This page is normative for surface syntax. [[architecture/SEMANTICS]] is normative for static and dynamic meaning. Private local proposal material is design input only where distilled into this vault; unresolved private examples do not override semantics and must not be exposed in repository history.

## Source and Lexical Rules

- Source is UTF-8 [[Source Text]]. Invalid UTF-8 is diagnostic `E0001` before lexing.
- Whitespace separates tokens but is otherwise insignificant outside strings.
- `//` starts a line comment. `/* ... */` block comments nest; an unterminated block comment is retained as trivia and produces `E0003` over the complete consumed comment.
- `///` starts a documentation comment and `/** ... */` is its block form. A run of them immediately above a declaration, with nothing but whitespace between, is that declaration's documentation; it is preserved as trivia like any other comment and is never syntax. `////` is an ordinary line comment, not documentation, so a row of slashes stays a visual separator.
- Identifiers start with a Unicode letter or `_` and continue with Unicode letters, decimal digits, or `_`; keywords are ASCII lowercase and reserved. Full Unicode XID conformance is deferred until a pinned Unicode-table dependency is admitted.
- Value identifiers may use `snake_case` or `camelCase`; public API formatter preference is `snake_case`. Types, traits, modules, and variants use `PascalCase`. Constant declarations use `UPPER_SNAKE_CASE`.
- Numeric-literal digits are ASCII. `_` may occur only between digits. Integer bases use lowercase `0b`, `0o`, or `0x` and require at least one base-valid digit. An integer may end in one closed lowercase width suffix: `i8`, `i16`, `i32`, `i64`, `i128`, `u8`, `u16`, `u32`, `u64`, or `u128`; the suffix is part of the literal token, including after a base-prefixed body.
- Decimal floats require either `.` followed by a decimal digit or an `e`/`E` exponent. Exponents allow one optional `+`/`-` and require digits. A float may end in the closed lowercase suffix `f32` or `f64`; the suffix is part of the literal token. The closed lowercase suffix `d` selects `Decimal` and is admitted after either shape, so `1d` and `1.5d` are both decimal literals while `1f32` and `1.5u8` stay malformed. A dot not followed by a digit remains punctuation, so `1..2` is integer, range, integer. Malformed owned numeric candidates are retained as `Invalid` and produce `E0004`.
- Input that ends before a construct is closed reports `E1000` rather than `E1001`: a file that ran out is a different mistake from a wrong token, and naming the end of input says the construct was never closed at all.
- Strings are UTF-8 text with `\n`, `\r`, `\t`, `\\`, `\"`, `\0`, and `\u{HEX}` escapes. A `{ expression }` segment interpolates, and `\{` and `\}` write a literal brace; the rules are stated with the semantics below. A `}` with no interpolation to close is `E0008` rather than silently becoming text. Raw CR/LF is not admitted.
- Character literals contain exactly one Unicode scalar value after escapes and additionally admit `\'`. Raw CR/LF is not admitted.
- Quoted input that reaches EOF or raw CR/LF before its closing delimiter produces E0002 without consuming the line break. Unknown escapes produce E0005. `\u{HEX}` requires one through six ASCII hexadecimal digits and rejects surrogates and values above U+10FFFF with E0006. Closed characters whose decoded payload is not exactly one scalar produce E0007.
- A decoded scalar not owned by trivia, quoted, number, identifier, or symbol scanning is retained as a one-scalar `Invalid` token with E0099; lexing then continues.

## Reserved Keywords

`module import export as let var const mut fn async return if else match case for in while loop break continue type enum struct trait impl where await task spawn comptime macro true false null unsafe with scope dynamic`

`enum`, `struct`, `task`, and `spawn` are reserved for compatibility even where v1 canonical syntax uses `type` and structured `scope` forms.

## Module and Declaration Grammar

```ebnf
program          = module_decl, import_decl*, top_declaration*, EOF ;
module_decl      = "module", module_path ;
module_path      = upper_ident, (".", upper_ident)* ;
import_decl      = "import", module_path, import_suffix? ;
import_suffix    = "as", upper_ident
                 | "{", import_item, (",", import_item)*, ","?, "}" ;
import_item      = ident ;
top_declaration  = attribute*, "export"?, (const_decl | function_decl | type_decl | trait_decl | impl_decl | macro_decl | derive_decl | derive_impl_decl | attribute_declaration) ;
attribute        = "@", lower_ident, ("(", literal, (",", literal)*, ","?, ")")? ;
attribute_declaration = "attribute", lower_ident, ("(", literal_kind, ("," literal_kind)*, ","?, ")")? ;
literal_kind     = "Str" | "Int" | "Float" | "Decimal" | "Bool" | "Char" | "Field" ;
literal          = integer | decimal | string | char | "true" | "false" | "null" ;
type_decl        = "type", upper_ident, type_params?, "=", type_definition, derives_clause? ;
derives_clause   = "derives", trait_ref, (",", trait_ref)*, ","? ;
trait_ref        = type_ref ;
derive_decl      = "derive", trait_ref, "for", lower_ident, ":", ("Record" | "Sum"), "{", function_decl*, "}" ;
derive_impl_decl = "derive", "impl", trait_ref, "for", type_ref ;
macro_decl       = "macro", lower_ident, "(", macro_params?, ")", ("=", expression | block) ;
macro_params     = macro_param, (",", macro_param)*, ","? ;
macro_param      = lower_ident, ":", macro_kind ;
macro_kind       = "expr" | "ident" | "block" ;
macro_call       = lower_ident, "!", "(", (expression, (",", expression)*, ","?)?, ")" ;
const_decl       = "const", constant_ident, (":", type_ref)?, "=", expression ;
local_binding    = ("let" | "var"), lower_ident, (":", type_ref)?, "=", expression
                 | "const", constant_ident, (":", type_ref)?, "=", expression ;
block            = "{", statement*, "}" ;
statement        = local_binding | return_stmt | break_stmt | continue_stmt | expression ;
return_stmt      = "return", expression? ;
break_stmt       = "break", loop_label?, expression? ;
continue_stmt    = "continue", loop_label? ;
loop_label       = "@", lower_ident ;
dynamic_type     = "dynamic", upper_path ;
function_decl    = "async"?, "fn", lower_ident, type_params?, "(", params?, ")",
                   ("->", type_ref)?, where_clause?, (block | "=", expression) ;
params           = param, (",", param)*, ","? ;
param            = lower_ident, (":", type_ref)?, ("=", expression)? ;
type_decl        = "type", upper_ident, type_params?, "=", (record_type | sum_type | type_ref) ;
record_type      = "{", field_decl, (",", field_decl)*, ","?, "}" ;
field_decl       = "mut"?, lower_ident, ":", type_ref ;
sum_type         = "|"?, variant, ("|", variant)+ ;
variant          = upper_ident, ("(", type_list, ")" | record_type)? ;
trait_decl       = "trait", upper_ident, type_params?, where_clause?, "{", trait_member*, "}" ;
trait_member     = "async"?, "fn", lower_ident, type_params?, "(", params?, ")",
                   ("->", type_ref)?, where_clause?, (block | "=", expression)? ;
impl_decl        = "impl", type_params?, type_ref, "for", type_ref, where_clause?, "{", function_decl*, "}" ;
(* impl[T] Holds[T] for Boxed[T] — the parameters bind across the trait and the target *)
```

Rules:

- A file has exactly one module declaration and no top-level executable statements.
- Module names match the manifest-relative file path.
- Imports are absolute. Wildcard imports are prohibited: a reader must be able to answer "where did this name come from" from the import list alone.
- `Core.*` is the language's own namespace and holds the implicit prelude. `Std.*` is the standard library shipped with the compiler; see [[architecture/STDLIB]] for the modules and their guarantees. Neither is implicitly imported except `Core.Prelude`.
- A `Std.*` module resolves from the program's source root first and the compiler's library root second, so a program may shadow a shipped module deliberately and visibly. Dependency packages cannot shadow these roots. There is no network step for shipped modules.
- `import M` binds the module qualified, `import M as N` binds it under `N`, and `import M {a, b}` binds the named items unqualified. The three forms are the whole import vocabulary.
- Declarations are private unless `export`.
- `constant_ident` is an identifier composed of uppercase Unicode letters, decimal digits, and `_`, beginning with an uppercase letter or `_`; at least one uppercase letter is required.
- `lower_ident` begins with `_` or a Unicode letter that is not uppercase; remaining characters follow the identifier lexical rule. The single `_` spelling is reserved for discard patterns and is not a binding name.
- Module-scope values are `const` only. Runtime `let` and `var` bindings are admitted inside blocks, preventing module-load execution and global mutable state.
- `let` is immutable, `var` is mutable, and `const` is evaluated and stored at compile time.
- A statement ends at a line break unless the expression is explicitly continued. Two statements written on one line are not separated — the language has no statement terminator — and the second is rejected with `E1049`, reported once per block and never where recovery has already reported something else. A line break continues the previous statement when the preceding line ends with a binary operator awaiting its right operand, when the following line begins with `.`, `?`, or `.await`, or when the following line begins with a binary operator that has no prefix form. That last case is decided by the operator alone and never by indentation: an operator with no prefix form cannot begin anything, so a line starting with one had no reading but a parse error, and continuing it cannot change a program that already had a meaning. `-`, `&` and `*` do have a prefix form, so a line beginning with one ordinarily starts a statement — `total` then `-1` is a negation on its own line, not a subtraction — and the joined reading is written by ending the line above with the operator instead. There is one refused mixed shape: after an expression has already continued through a line-leading binary operator, a following line-leading `-`, `&`, or `*` is `E1055`, because the page has established a leading-operator chain and silently ending it at the first prefix-capable spelling changes arithmetic or dereference meaning. The diagnostic asks the writer to put it at the end of the preceding line when continuation was intended, or parenthesize the prefix expression when a new statement was intended. At statement scope the operator remains available to ordinary recovery; inside a delimited expression, where it cannot be a sibling statement, recovery advances to the enclosing separator or closer so that one ambiguity does not fabricate a missing-delimiter error. A line-initial `(` or `[` starts a new statement and never becomes a call or index. Keywords that cannot begin a statement, such as `else`, always continue the construct that requires them.
- A block yields its final unterminated expression statement. Without one, it yields `Never` when its final statement is a direct `return`, `break`, or `continue`, because that path cannot reach the block boundary; every other resultless block yields `()`. A nested control form that may fall through does not make its containing block `Never` merely because one of its own paths transfers control.
- **A value has methods from exactly two places**: the closed sets the compiler wires into `Array`, `Str`, `Map`, `Set`, and `Char`, and the `impl` blocks a program writes. Everything else is a module function called on the value as an argument — `Option.unwrapOr(value, fallback)`, not `value.unwrapOr(fallback)` — because `Option` is an ordinary sum type and nothing has implemented anything for it. A program that wants method syntax for its own type writes an `impl`, which is the same mechanism the standard library would use.
- **Text reads itself as a number.** `toInt()`, `toFloat()`, and `toDecimal()` are built-in `Str` methods answering `Option[Int]`, `Option[Float]`, and `Option[Decimal]`. Each reads the whole text — an optional sign, then the number — with no surrounding space and no digit separators, so the same text is accepted or refused the same way everywhere. `toInt` requires ASCII digits fitting `Int`; `toFloat` requires digits on at least one side of an optional point and an optional exponent, rounds correctly, and refuses `inf`, `nan`, and values past binary64; `toDecimal` keeps the digits and scale written.
- **A value has methods from exactly two places**: the closed sets the compiler wires into `Array`, `Str`, `Map`, `Set`, and `Char` — together with `toText()`, which every value answers — and the `impl` blocks a program writes. Everything else is a module function called on the value as an argument — `Option.unwrapOr(value, fallback)`, not `value.unwrapOr(fallback)` — because `Option` is an ordinary sum type and nothing has implemented anything for it. A program that wants method syntax for its own type writes an `impl`, which is the same mechanism the standard library would use.
- **Every value answers `toText()`** with the text `display` writes for it — the text interpolation places — typed `fn() -> Str`. A field or method named `toText` that the value's type declares, or a trait bound supplies, is found first and wins — also where the value is reached through an unbounded type parameter — so a type renders its own way by implementing one. `Bytes` keeps its own `toText()`, which answers `Option[Str]` because not every byte sequence is text. The method is a value like any other method: `let render = count.toText` binds the receiver. Text had no method of this kind on any type but `Char`, so a message built from a number, a flag, and a record mixed three spellings; one name that every value answers is what lets a writer turn a value into text without first knowing its kind.
- `Array` and `Str` carry closed sets of built-in methods. Every one answers with a new value rather than changing its receiver, so writing one as a statement does nothing and is reported as `W3002`. Text indices count Unicode scalars, and an index outside the text is `E7004`.
- A line break ends a statement, so a line that begins with `-` is a new, negated expression rather than the continuation of the line above. A statement whose value is dropped that way, or one that is only arithmetic, a comparison, a literal, or a name, is reported as `W3004`, and a discarded collection result as `W3002`. The value of a statement is dropped, so the branches of an `if` without `else`, of an `if` or `match` in statement position, and of a loop body need not share one type. A function declared `-> ()` drops what a call, an `await`, a conditional or a match at its end answers. A call standing alone is not reported: discarding an answer is pointless, not wrong.
- **`charAt` and `slice` cost what they skip; `drop` and `take` cost what they move.** Text is stored so that reaching the *n*th character walks past the first *n*, which makes an index into a long text expensive and a scan that carries an index quadratic. `drop` and `take` pay only for the characters they move over, so a reader that carries the text it has not consumed yet advances in constant time and scans a whole input in linear time. That is the difference between a parser that handles a line and one that handles a file.
- **A running program loops for as long as its work takes.** A `const` initialiser is folded while the compiler runs, so a loop that never ends there is a build that never ends, and it is stopped with `E7002`. A program the reader asked to run is bounded by the machine, exactly as in any other language: an input of any size needs more steps than a fixed count allows, so a bound there is not a safety property but a language that cannot read a file.
- A function literal is written `fn(params) => expression` or `fn(params) -> Type { block }`, reusing the same `fn` the function type uses. It is also written `|params| expression`, with `||expression` for one that takes nothing and `|params| -> Type { block }` where the result is worth stating. The two spellings build the same value and nothing after the parser can tell which was written; `fn` says what a function *is*, which a declaration needs, while an argument to `map` does not, and three tokens of ceremony around a one-token body is the difference between a program that reads as what it does and one that reads as how it is spelled. The bars cannot be mistaken for the operator or the variant separator they share a spelling with, because a bar in operand position is never either of those. `async` precedes both spellings. A line beginning with a literal's bar starts a statement rather than continuing the line above, which is what lets a literal be a block's result — the place a literal most often goes in a language whose blocks are expressions. It captures the bindings in scope where it is written, takes no default arguments, and is not generalized: its type is fixed at the point it appears. What it captures is a **copy**, so an assignment to a captured name would write the copy and leave the original as it was — the program would state an intent nothing carries out, and the value read afterwards would simply be the old one somewhere else. That assignment is `E3076`, written where the assignment is: return the value instead, or carry it in what the closure answers. A name the closure itself declared is its own and may be assigned freely, and reaching through a captured value to a field or element is a question about that value rather than about the capture.
- A function literal's unwritten parameter types come from the function it is passed to. A member read on a value whose type never settles is the warning `W3008` at the end of the module, not reported when the module already has an error, and `join` on an array whose elements are neither `Str` nor `dynamic` is `E3121`. A `dynamic` element may hold text, which only the running program knows, so there the checker accepts and `join` stops with `E7001` at run time when a member does not hold text. Every other element type is `E3121` at check time, a type parameter and an empty array of a known non-text type included.
- **A range is a value**, written `a..b`, `a..=b`, `a..`, `..b`, `..=b`, or `..`. It holds its two ends and a rule for reading them rather than the values between them, so `0..1_000_000` is three fields and not a million: it may be bound to a name, passed to a function, stored, compared, and rendered as it was written. Its ends are whole numbers, and its type is `Range[Int]`. `for x in range` walks it one value at a time without building it, so the memory a loop over a range costs does not depend on how far it counts. A range missing either end has no finite extent, so it cannot be measured, walked, or handed back as values, and a method that needs both ends is refused with `E7004` rather than returning a made-up length or running out of memory; `contains` still answers, since a missing end excludes nothing. A range cannot be chained — `1..2..3` names no value and is `E1062` — and `..=` with no end is `E1063`, since an inclusive end that is not written includes nothing in particular. Built-in methods: `length()`, `isEmpty()`, `isBounded()`, `isInclusive()`, `contains(x)`, `start()`, `end()`, `toArray()`, `reverse()`, `step(n)`, `sum()`, `map(f)`, `filter(f)`, `reduce(f, init)`. `length` and `contains` are arithmetic and answer in the same time however far the range reaches; `length` and `sum` still report `E7005` if their exact answer does not fit `Int`. Everything that skips or reverses answers with an `Array`, because a range counts upward by one and a value that does not cannot answer `contains` or `length` the way a range does.
- **Indexing by a range is a slice**: `items[2..5]`, `items[2..]`, `items[..5]`, `items[..]`, `items[1..=3]`. A stretch of an array is an array, of text is text, of bytes is bytes; a tuple is refused with `E3006`, because its members may differ and the type of a stretch of one depends on which stretch. An absent end is answered by the value being sliced rather than by the writer measuring it first. A slice must lie within the value and be in order: reaching past the end is `E7004` rather than a quiet clamp, because a clamped slice hands back a different sequence than the one asked for and hides the arithmetic that produced the bounds.
- A tuple is indexed by a literal position. Its members have different types, so a computed index has no single type and is reported as `E3027`.
- A tuple's first two parts may also be read by name, as `pair.first` and `pair.second`, for a tuple long enough to hold them. A part is not a place, and a name the tuple does not have is `E3005` (#1408).
- `Map[K, V]` and `Set[T]` are wired-in collections built with `mapOf` and `setOf`. Both keep their contents in key order, so two are equal when their contents are however they were built, and a value the language cannot order — a function, a task — is refused as a key with `E7008`.
- An empty tuple `()` is the unit value and has the unit type.
- `{ expression }` inside a string literal interpolates: the expression is evaluated, rendered through `display`, and concatenated. `\{` and `\}` write a literal brace. A `}` with no interpolation to close is `E0008`; an interpolation that is empty or never closes is `E0010`. An interpolation holds one expression: text after that expression inside the braces is `E1080`, and a `:` there points to `Std.Fmt` for formatting.
- The prelude provides the effects a program may perform — output, input, files, directories, arguments, environment, a monotonic clock, and `exit`. Each answers with `Result[T, Str]` rather than raising, since the language has no exceptions. A module-scope `const` is folded at compile time and may reach none of them, which is reported as `E7009`.
- Exported and asynchronous functions require explicit parameter and return types; synchronous private functions may infer omitted types when inference is unambiguous. An async declaration must expose a complete surface result before any caller can normalize it into stable `Task[S, E]` channels.
- Default arguments are type-checked in the function declaration's lexical environment. They may reference module constants and earlier parameters, but not caller locals, later parameters, mutable global state, async operations, or unsafe operations. At a call, supplied arguments evaluate first from left to right; omitted defaults then evaluate in parameter order using already bound earlier parameter values. Any declared recoverable failure is part of the call expression's ordinary failure behavior.

## Type Grammar

```ebnf
type_ref         = reference_type | function_type | parenthesized_type | named_type ;
reference_type   = "&", "mut"?, type_ref ;
function_type    = "async"?, "fn", "(", type_list?, ")", "->", type_ref ;
parenthesized_type = "(", ")"
                   | "(", type_ref, ")"
                   | "(", type_ref, ",", type_list?, ")" ;
named_type       = module_path_or_type, ("[", type_list, "]")? ;
type_list        = type_ref, (",", type_ref)*, ","? ;
type_params      = "[", type_param, (",", type_param)*, ","?, "]" ;
type_param       = upper_ident, (":", type_ref, ("+", type_ref)*)? ;
where_clause     = "where", constraint, (",", constraint)* ;
constraint       = upper_ident, ":", type_ref, ("+", type_ref)* ;
```

- Built-ins: signed/unsigned fixed integers through 128 bits, target-width `Int`/`UInt`, `Float32`, `Float64`, `Bool`, `Char`, `Str`, unit `()`, never `Never`, `BigInt`, and `Decimal`.
- `Float` aliases `Float64`; aliases are transparent and may not create overload distinctions.
- `Option[T]` represents absence. Ordinary types exclude `null`.
- `Array[T, N]` requires non-negative compile-time `N`.
- Generic type arguments use square brackets consistently.
- `()` is unit, `(T)` groups one type without adding structure, and a comma forms a tuple; type lists admit one trailing comma.
- In a template condition a tuple pattern may hold one `..infer R`, which binds the elements the other patterns leave; it may bind none, and a second `..infer` or `.._` is `E1077`.
- A function whose type parameter is bounded by a shape, `fn nameOf[T extends { name: Str }](x: T) -> Str`, is used with its type argument written, `nameOf[User]`, wherever an expression may stand. A use without it, or with a type that lacks the shape, is `E1072`. Its body may read only what the bounds promise, and is checked where it is written. An exported one is imported as any function is, `Shapes.nameOf[User]`, and means what it means in its own module; what it reads from that module must be exported too, and it may not use a macro, or it is `E1071`. A type bounded by a shape, `type Box[T extends { name: Str }] = { item: T }`, is exported and imported under the same rule.
- A template condition, comprehension filter (`when T[K] extends P`) or `match` arm whose compared types hold a type parameter still open in the enclosing function, type, trait or implementation (or `Self` in a trait) is answered only when every type that parameter can stand for gives the same answer; otherwise it is `E1078`. In an implementation `Self` names the type the implementation is for, so a condition on it is answered for that type, and only a parameter that type holds stays open. A function with `fn f[T extends _]` is built for each type, so its conditions are answered there.
- A trait named in a template's `extends` is refused with `E1081`, wherever the template is written, because it is judged before any implementation is known.
- In a template `match`, an arm names what it matched with a type name starting uppercase, as `infer` does: `case Option(U) => U`. `case _` takes any type and names nothing. `Record(R)` and `Sum(S)` take a declared record or sum and name the type itself; `Option(U)` and `Array(U)` name the element; `Fn(P, R)` and `AsyncFn(P, R)` name the parameters as a tuple and the result; a plain name takes any type. A name an arm binds hides a template parameter of the same name in that arm. A type no arm takes is `E1079`, and a lowercase name is `E1011`.
- Generic constraints are nominal trait bounds; v1 has no specialization, implicit arguments, or default generic type parameters on functions.
- A type parameter states how many type arguments it takes. A bare `T` takes none and stands for a type; `F[_]` takes one and stands for a constructor of one argument; `F[_, _]` takes two. The arity is written in the declaration and never inferred from use, so the declaration says what the parameter is and a wrong application is reported where it is written.
- A parameter may be applied to exactly the number of arguments its declaration takes, and `E3038` reports every other case — a bare parameter given arguments, and one of higher kind given the wrong number.
- A trait may take a parameter of higher kind, so `trait Mappable[F[_]]` is admissible and its members may write `F[A]` and `F[B]`. An implementation names a bare constructor: `impl Mappable[Box] for Box`.
- A constructor is never partially applied and never written as a computation over types. Unification solves a parameter against a constructor of the same arity and its arguments pairwise; anything outside that is a mismatch rather than a search. See [[ADR-0014 Parameters of Higher Kind]].
- A synchronous function type `fn(A) -> T` has no recoverable failure unless `T` is explicitly `Result[S, E]`; its normalized semantic signature is success `S`, failure `E`, capability `Sync`. `fn(A) -> T` otherwise normalizes to failure `Never`.
- An asynchronous function type is written `async fn(A) -> T`. Calling it produces `Task[T, Never]`; when its declared return is `Result[S, E]`, calling it produces `Task[S, E]`. This spelling preserves async capability and recoverable failure in first-class function types.

## Data Types and Patterns

```pudu
type User = { id: Int64, name: Str }

type Result[T, E] =
  | Ok(T)
  | Err(E)
```

```ebnf
pattern          = pattern_alt, ("|", pattern_alt)* ;
pattern_alt      = "_"
                 | lower_ident
                 | literal, ((".." | "..="), literal)?
                 | "(", pattern, (",", pattern)*, ","?, ")"
                 | module_path_or_type, ("(", pattern, (",", pattern)*, ","?, ")")?
                 | module_path_or_type?, "{", field_pattern, (",", field_pattern)*, (",", "..")?, ","?, "}" ;
field_pattern    = lower_ident, (":", pattern)? ;
```

```ebnf
tuple_expr       = "(", expression, ",", (expression, (",", expression)*, ","?)?, ")" ;
array_expr       = "[", (expression, (",", expression)*, ","?)?, "]" ;
set_expr         = "#", "{", (expression, (",", expression)*, ","?)?, "}" ;
record_expr      = module_path_or_type, "{", (".." , expression, ",")?, field_init, (",", field_init)*, ","?, "}" ;
field_init       = lower_ident, (":", expression)? ;
if_expr          = "if", expression, block, ("else", (if_expr | if_let_expr | block))? ;
if_let_expr      = "if", "let", pattern, "=", expression, block,
                   ("else", (if_expr | if_let_expr | block))? ;
match_expr       = "match", expression, "{", match_arm+, "}" ;
match_arm        = "case", pattern, ("if", expression)?, "=>", (expression | block) ;
while_expr       = loop_label?, "while", expression, block ;
while_let_expr   = loop_label?, "while", "let", pattern, "=", expression, block ;
loop_expr        = loop_label?, "loop", block ;
for_expr         = loop_label?, "for", pattern, "in", expression, block ;
comptime_for_expr = "comptime", "for", lower_ident, ":", type_ref, "in", expression, where_clause?, block ;
```

- An array literal `[a, b, c]` builds an `Array[T]` value. `[]` is the empty array. Arrays are immutable persistent sequences backed by a fingertree: `push`, `insert`, and `remove` return new arrays with structural sharing, so no update copies the entire collection. Built-in methods: `length()`, `get(i)`, `indexOf(x)`, `contains(x)`, `push(x)`, `pop()`, `insert(i, x)`, `remove(i)`, `slice(i, j)`, `reverse()`, `map(f)`, `filter(f)`, `reduce(f, init)`, `sortBy(before)`. `sortBy` is a stable sort by a comparison that answers whether its first argument goes before its second. Indexing an array with `arr[i]` reads the element; out-of-bounds is `E7004`. `for x in arr` iterates elements.
- A set literal `#{a, b, c}` builds the same ordered persistent `Set[T]` value as `setOf([a, b, c])`. Members evaluate from left to right, duplicate values collapse under the Set's existing key equality, and iteration and rendering follow key order rather than source order. A trailing comma is admitted. `#{}` needs a contextual `Set[T]`; if no statement-boundary context determines `T`, `E3037` asks for an annotation. A member the language cannot order is refused with `E7008`, exactly as by `setOf`.
- Record fields are immutable unless explicitly marked `mut` in the type declaration.
- A pattern alternation binds with `|`; a range pattern joins two literals with `..` or `..=`. `_` never binds, a bare lowercase identifier always binds, and an uppercase path is a constructor even with no payload.
- A record pattern may end with `..` to ignore the remaining fields; a field pattern without `:` binds the field to its own name.
- `match` arms are introduced by `case`, may carry an `if` guard, and produce an expression or a block after `=>`. Arms are separated by line breaks like every other construct.
- `if let PATTERN = EXPRESSION` tests one refutable pattern without spelling a two-arm `match`. The expression evaluates once; bindings exist only in the then block; failure evaluates the optional else branch or yields `()`. `else if let` nests like `else if`. A syntactically irrefutable pattern is `E1056`: use ordinary `let` when matching cannot fail. Pattern bindings are not boolean operands and therefore cannot be inserted into `&&` or `||` chains.
- **`let PATTERN = EXPRESSION` takes a value apart** where the pattern is one a binding can answer: `let {x, y} = point`, `let (a, b) = pair`, `let [head, ..rest] = items`. `var` binds parts that may be assigned, and an optional annotation after the pattern describes the subject as a whole — the only place a reader can state the type of a value that never receives one name. The names it introduces belong to the block the statement stands in, and the subject is read against the scope as it stands, so `let [x, ..rest] = x` reads the outer `x`. A pattern that tests a tag, a literal, or a range has nowhere to go when it does not apply and is `E1059`: write `let … else`, which does. A sequence's length is the one exception — it is checked where the binding runs and reported there with `E7013`, exactly as reading past the end of the same sequence already is, because requiring a fallback for it would mean writing one at every `let [first, ..rest] = items`.
- **A sequence pattern** is written `[a, b]`, `[first, ..rest]`, `[..front, last]`, or `[first, ..middle, last]`. What precedes the `..` is taken from the front and what follows it from the back; the rest holds everything they did not take, and `..` or `.._` skips it instead of naming it. At most one `..` is admitted, because two would leave no way to say which holds a given element, and a second is `E1050`. It matches an array. A tuple is not a sequence here: its members may differ, and binding them all at the one element type the pattern implies would claim something the tuple does not say — take a tuple apart with `let (a, b) = pair`.
- `let PATTERN = EXPRESSION else BLOCK` binds a refutable pattern for the **remainder of the enclosing block**. The expression evaluates once. The `else` block must not fall through — its type is `Never`, which `return`, `break`, `continue`, and a diverging call all satisfy — and `E3036` says so when it can. That divergence is what earns the binding its scope: every statement after it runs only where the pattern matched. A syntactically irrefutable pattern is `E1057`: use ordinary `let` when matching cannot fail. Which form a `let` opens is settled by the token after it, since a binding names a value: a lowercase identifier is always the ordinary binding, and a constructor path, tuple, record, sequence, literal, or `_` opens a pattern. Whether that pattern form carries a fallback is settled by the `else`, and each form asks the opposite thing of the pattern — with a fallback it must be able to fail, without one it must not test anything a binding cannot recover from. `E1057` therefore reports `let _ = v else { … }` and `let (a, b) = pair else { … }`, which cannot fail, and `E1059` reports `let Some(x) = v` with no fallback, which can. Where `if let` binds inside its own block, `let … else` binds after itself, and neither subsumes the other — the first is for a value used once, the second for a value every following step depends on.
- A method may be called qualified by the type that implements it or by the trait that declares it: `Bot.label(&bot)` and `Speak.label(&bot)` both select `label`. The trait form is how a program picks one provider when several traits declare the same member for one type.
- **A type declared under a built-in type's name is a different type, and so are its methods.** A module may declare `type Range = { low: Int }`; `Range{low: 1}.toArray()` then runs that type's implementation and `(0..4).toArray()` still runs the built-in range's, as the checker types them. A variant named like a built-in type (`Str(Str)`) is likewise its sum's, never the built-in `Str` (#529).
- A qualified call passes the receiver as an ordinary first argument, so a method declared with `self: &Self` takes a borrow. Method-call syntax borrows the receiver for you; the qualified form does not, because it is an ordinary call.
- `dynamic Trait` is a type: some value implementing that trait, whose own type is not named. It is the one place the language admits a value whose concrete type is not known at the use site, and it is what a heterogeneous collection needs — `Array[dynamic Listener]` holds any mix of implementations, and a fourth implementation added elsewhere needs no edit where the array is walked.
- Only a trait may follow `dynamic` (`E3031`). A trait written in type position without it is `E3030`, which names `dynamic` as one of the two forms that work.
- A concrete type widens into a dynamic one wherever a dynamic type is expected, and only there: a widening is not a conversion the reader has to write, but a narrowing is a `match`. A type that does not implement the trait is `E3032`.
- The expectation reaches into an `if`, a `match`, an array literal, a block, and a record field, so branches of different types each widen against what the context asked for rather than against each other. A field declared `Array[dynamic Node]` therefore takes a literal of mixed implementations, which is what a composite needs. Without that, two implementations of one trait would disagree before the declared type was ever consulted.
- A trait member returning `Self` is not callable through a dynamic value: the caller would have no type to give the result. That restriction is the honest one — the concrete type is exactly what a dynamic value does not carry.
- A member a module does not export is `E3033`, reported where it was written. The diagnostic names the *member*, not the module alias, and says that a built-in method is called on the value itself — `value.length()` rather than `Text.length(value)` — because that is the mistake it almost always is.
- **A type a module does not declare is `E3035`**, the same mistake for a type that `E3033` is for a value. Only the head of a type path is resolved — a later segment selects through a module, and that needs types to decide — so an unfound qualified name used to become a nominal type of its own named after what was written, and `M.Map[Str, Int]` was a different type from `Map[Str, Int]`. The rule is applied only where the module named was actually read, because a type a module really declares is indistinguishable from one it does not when its interface was never available.
- Declaring the same member in two traits for one type is legal. Only an unqualified call has to choose, and that call is rejected until it is written qualified.
- A record is built by naming its type and its fields: `User{id: 1, name: n}`. A field written without `:` takes the value of the binding with the same name, mirroring the record pattern's shorthand.
- A record may instead be written as another record with some fields different: `User{..existing, name: n}`. The base comes first, must already be that record type, and the fields that follow replace what it held; every field not written keeps the base's value. Without this, changing one field of a ten-field record means writing the other nine out, and those nine are nine chances to copy one wrong while the field the expression is actually about is invisible among them. The leading `..` is the token a range uses, which is unambiguous here because no range is admissible in field position. It is written tight against the record it changes — `Thing{..base, name: n}` — because nothing precedes it as an operand there; between two operands it is the range it has always been, and is spaced as one. The order of the fields is the order the type declared them, whichever way the record was written, so two equal records compare and render alike.
- A record construction is not admitted directly in the condition of `if` or `while`, the scrutinee of `match`, or the iterated expression of `for`, because `if READY { ... }` would otherwise be ambiguous with a block. Parenthesize the construction to use one there.
- A parenthesized expression groups; adding a comma makes it a tuple, and `(e,)` is the one-member tuple. This mirrors the type grammar, where `(T)` groups and `(T,)` is a tuple.
- `while` and `for` are expressions of type `()`; `loop` has the type its `break` statements carry, and `Never` when it has none. Their bodies are blocks, and `break`/`continue` are statements valid only inside them.
- A loop may be labelled by writing `@name` directly before it. `break @name` and `continue @name` act on the loop that label names rather than the nearest enclosing one, which is how a search leaves an outer loop from inside an inner one. The `@` is required: without it, `break outer` could not be told apart from breaking with the value of a binding called `outer`.
- A compile-time loop binds one name with its type written down — `comptime for field: Meta.Field[T, F] in Meta.fields[T]() where F: Encode { ... }` — because unrolling needs one type per element. The optional `where` clause is the ordinary generic constraint list.
- A label may name only a loop (`E1053`). A `break` or `continue` outside every loop is `E2016`, and one naming a label no enclosing loop carries is `E2017`; both are reported before the program runs. A label repeating one already enclosing it is `W2002` — the inner one wins, but the outer loop can no longer be named.
- A function body is never inside a loop that encloses its definition: a closure may outlive the loop entirely, so a `break` written in one is `E2016`.
- Sum variants are namespaced by their type; qualification is required when ambiguous.
- **A variant may name its payload elements**, written `Circle{ radius: Int }`. `Circle{radius: 2}` builds one and `case Circle{radius}` matches it, and every field must be supplied at a construction, exactly as a record's must.
- **The declaration chooses the spelling, and only one spelling reaches the value.** A variant that named its payload is never called and never used as a value — `Circle(2)`, `Shape.Circle(2)`, a bare `Circle` stored in a binding, and `case Circle(r)` are all `E3034`. Were both admitted they would build two things that no one pattern could match, and a program that mixed them would type check and then find no arm at run time. A variant that named nothing is unchanged: it is still a constructor and still a function.
- **Naming a variant is a test, not a binding.** `case Circle{radius}` matches one variant of several, so it never covers the whole type the way a record type's own `case Boxed{value}` does. A named field that tests rather than binds covers nothing at all: `case Circle{radius: 0}` leaves `Circle` for a later arm, which is the rule `case Ok(1)` already followed.
- A variant's fields are reachable only through a pattern. There is no `shape.radius`, because the value may be another variant and no field access could say what it would mean.
- **A type declaration's parameters are instantiated at every use.** `type Boxed[T] = { value: T }` makes `Boxed{value: 7}` a `Boxed[Int]`, and reading `value` from it gives `Int` — not the declaration's parameter, which nothing could ever satisfy. This holds for records exactly as it already did for sums, and in every position a type is used: construction, field access, and patterns.
- **An implementation provides what its trait declares.** Leaving out a member the trait gives no body is `E3123`, writing one it does not declare is `E3124`, giving one another signature is `E3125`, and writing one twice is `E3126`. The receiver, `async` and the type parameters are part of the signature; their names are not. A member may ask its type parameters for fewer bounds than the trait and not for more.
- **An implementation may carry its own type parameters**, written `impl[T] Trait[T] for Boxed[T]`. Inside it, `Self` is the target *with its arguments* — `Boxed[T]`, not a bare `Boxed` — and the implementation's parameters are rigid in its methods, exactly as a function's are inside its body. Bounds written on those parameters are in force there too, so `impl[N: Ord + Add] Sequence[N, N] for Range[N]` may call what `Ord` and `Add` promise.
- A trait may carry its own type parameters, written `trait Holds[T] { ... }`, and an implementation says what they are for the type it is written for: `impl Holds[Int] for Box`. The parameters are rigid inside the trait's members.
- A trait-qualified call is typed from the implementation it will run, not from the trait's declaration. `Holds.get(&box)` has the result `Box`'s implementation gives it, because the declaration deliberately leaves that open and only the implementation closes it. This is the same selection the evaluator makes for the same call.
- **A default member of a generic trait is typed at the implementation it is inherited by.** `trait Holds[T] { fn get(self: &Self) -> T  fn twice(self: &Self) -> (T, T) { ... } }` gives `twice` the result `(Int, Int)` on a value whose type implements `Holds[Int]`, by method syntax and by `Holds.twice(&value)` alike. `Self` and each of the trait's parameters are replaced together by what the implementation gives them, and a default's own type parameter stays its own even when the implementation names one of its parameters the same way (#528).
- **A default reaches every implementation of its trait, wherever the implementation is written.** An implementation in a module that imports the trait inherits its defaults exactly as one beside the trait does, and the default's body runs with the names of the module that wrote it: a private helper it calls is that module's, never a same-named function of the importer (#530).
- Matches are exhaustive for closed types. A guarded arm does not contribute exhaustiveness because its guard may be false.
- Pattern alternatives must bind identical names with identical inferred types.
- `_` ignores a value and never binds.

## Expression Grammar and Precedence

Operators bind in the following order, from the tightest level at the top to the loosest at the bottom. Binary levels carry a number that the parser names in its precedence table.

| Level | Operators | Associativity |
| --- | --- | --- |
| postfix | calls, indexing, member access, `?`, `.await` | left |
| prefix | `! - & &mut ~ *` | prefix |
| 11 | `*` `/` `%` `&*` `*\|` | left |
| 10 | `+` `-` `&+` `&-` `+\|` `-\|` | left |
| 9 | `<<` `>>` | left |
| 8 | `&` | left |
| 7 | `^` | left |
| 6 | `\|` | left |
| 5 | `..` `..=` (a range never chains) | none |
| 4 | `<` `<=` `>` `>=` `in` | none (does not chain) |
| 3 | `==` `!=` | none (does not chain) |
| 2 | `&&` | left |
| 1 | `\|\|` | left |
| 0 | `=` and the compound forms `+=` `-=` `*=` `/=` `%=` `&=` `\|=` `^=` `<<=` `>>=` `&+=` `&-=` `&*=` `+\|=` `-\|=` `*\|=` | right |

Bitwise operators sit above the comparisons, so `1 | 2 == 3` is `(1 | 2) == 3`, and `a || b | c` is `a || (b | c)`. Comparisons do not chain: a second comparison on the same line, as in `a < b < c`, `a == b == c`, or `a < b in c`, is refused with `E1076`, whose help says to join the comparisons with `&&` or to parenthesize one of them. Both operands have one type, and an operator is refused with `E3119` on a type it is not defined on: `+` takes numbers or `Str`; `-`, `*`, `/` and unary `-` take numbers; `%`, the wrapping and saturating operators, the shifts and the bitwise operators take integers; and the ordering comparisons take numbers, `Str`, `Char`, `Bool` and tuples of values that have an order. `==` and `!=` are defined on every type. An operator on a type parameter is judged by its use.

- A range is not an operator on two values but a form with two optional ends, so it sits at its band rather than in the binary table: `0..n + 1` runs to `n + 1` and `x in 0..n` compares the range. Whether an end is written is decided by the token that follows, and only a token that could begin an expression is read as one — which is what lets `items[2..]` read the bracket as the range ending. `..` and `..=` have a prefix form, so a line beginning with one starts a statement rather than continuing the line above, exactly as `-`, `&`, and `*` do.
- **Indexing takes one or more comma-separated indices**: `a[i]`, `a[i, j]`, `a[i, j, k, ...]`, with no limit on the count and no trailing comma. `a[i, j]` is one indexing with two indices and is distinct from `a[i][j]`, which indexes twice. Built-in arrays, strings and tuples take one index (`E3115`). Any other type is indexed through its `index` member from `Std.Index.Index[K, V]` and assigned through `setIndex` from `Std.Index.IndexMut[K, V]`; indexing with `[]` on such a type needs no import, but naming the traits (for example to write `impl Index[K, V] for T` or a bound `T: Index[K, V]`) needs `import Std.Index {Index, IndexMut}`; without it the name is `E2011`, an unresolved type name. The indices form the key: an array of them when `K` is `Array[I]`, otherwise the one index itself, or a tuple of exactly as many as `K` has members (`E3116`). The target runs first, then the indices left to right, then an assigned value. An element read through `index` is a copy: it may be replaced whole, but a part of it may not be assigned or lent (`E3117`); a type without `setIndex` cannot be assigned through `[]` (`E3118`) (#534).

- Assignment, plain and compound, is right-associative. The arithmetic, shift, bitwise and boolean levels are left-associative; ranges and comparisons never chain, and the parser refuses a second operator from the same comparison level (`E1076`). Semantic typing rejects operator chains whose intermediate result cannot serve as the next operand.
- Assignment is a statement-like expression of type `()` and requires a mutable place.
- A compound assignment `place op= value` is an assignment of type `()` with no value. It means `place = place op value`, with each index of the place worked out once and before the value. Its operation, overflow checks and errors are those of the written-out form. `++` and `--` are not operators. The rule is stated in [[Semantic System]].
- Function calls evaluate callee then arguments left-to-right.
- Blocks evaluate statements left-to-right and yield the final unterminated expression. Without one, a final direct control transfer yields `Never`; any fallthrough ending yields `()`.
- `if` with `else` and `match` are expressions whose reachable branch values must unify. An `if` without `else` has type `()` and yields `()` on normal completion, whether its condition is true or false. The taken block still runs completely; its normal trailing value is discarded. Return, break, continue, diagnostics, and existing cleanup pass through unchanged. A contextual dynamic expectation applies to the resulting unit, never to the discarded taken value. See [[ADR-0025-if-without-else-unit-results]].
- `return`, `break`, and `continue` have type `Never` at their valid control boundary.
- Every `break` leaving the same `loop` must carry the same type, which is that loop's type. A `break` carrying a value may leave only a `loop`: `while` and `for` finish when their own condition does, so a value carried out of one would exist on some runs and not others, and that is `E3029`.
- A range endpoint is evaluated exactly once, where the range is written rather than where it is used, so a range held in a binding and read twice reads its ends once each.
- `value in set` evaluates `value` first and `set` second, requires the right operand to be `Set[T]` and the left operand to be `T`, and answers `Bool`. In v1 this operator is deliberately Set-only; arrays, maps, strings, ranges, and user types do not acquire an implicit membership protocol. The keyword remains the separator in `for pattern in expression`, where the parser is already inside the loop head rather than an expression binary tail.

## Numeric Semantics

- A `Decimal` is an arbitrary-precision coefficient and a non-negative base-ten scale: the value is `coefficient * 10 ^ (-scale)`. Trailing zeros are significant and preserved, so `1.50d` renders as `1.50` and `scale` reports 2, while `1.5d` renders as `1.5` and reports 1. Equality and ordering follow the number rather than the digits, so the two compare equal. [[ADR-0007]] records why.
- Decimal addition, subtraction, and multiplication are exact and never round. A sum or difference carries the wider operand scale; a product carries the sum of the operand scales. No configured precision can truncate one.
- Decimal division is exact or it is an error. `1d / 4d` is `0.25d`; `1d / 3d` has no terminating base-ten expansion and reports `E7010`. Rounding is the decimal analogue of integer wrapping — a real answer altered to fit — and is equally impossible to get by accident. A program that wants a rounded quotient writes `Std.Decimal.divide(left, right, digits, mode)`, which never reports a non-terminating quotient because the caller already said what to do about one.
- There is no implicit conversion between `Decimal` and any other numeric type in either direction. `0.1` as a binary float is not the number `0.1`, and admitting it as `0.1d` silently would import the error the type exists to avoid. `Std.Decimal` supplies `fromInt`, `parse`, `toInt`, and `toFloat64`, and documents which of them lose information.

- Unsuffixed integer literals are arbitrary precision during inference, then must fit the context-selected integer type; when no context selects one, they default to `Int` and must fit it. A width suffix selects its exact signed or unsigned type and must fit that type. An out-of-range literal is `E3018`; suffixes do not introduce implicit numeric conversion.
- Unsuffixed floating literals and `f64` literals are `Float64`. The `f32` suffix explicitly selects `Float32`; context never narrows an unsuffixed literal. A finite spelling outside the selected IEEE range is `E3019`. Runtime `Float32` operations round every result to binary32 rather than calculating with hidden binary64 precision.
- Fixed-width `+ - *` are checked and report `E7005` at run time naming the type that could not hold the result; compile-time overflow is `E3018`. Wrapping `&+ &- &*` reduce into the type's interval and saturating `+| -| *|` clamp to its ends: the three are different operations. Bitwise operations are taken over the type's own width, a right shift keeps the sign only on a signed type, and a shift count that is negative or not below the width is `E7004`.
- **A literal is the type inference gave it, not the type it was spelled.** Writing `let count: Int8 = 127`, or passing `127` to a parameter declared `Int8`, makes that literal an `Int8`; only a literal inference left unconstrained is a platform `Int`. The width a declaration promised is therefore enforced on every value, not only on one written with a suffix — before this, `fn add(a: Int8, b: Int8) -> Int8 { a + b }` called with `127, 127` answered `254`.
- A prefix operator binds tighter than every binary one, so `*a * *b` is a product of two dereferences. A shift's count is a plain `Int` whatever the value's type is.
- A call may carry explicit type arguments, written `name[Type, Type](arguments)`. Fewer than the declaration's parameters may be written and the rest are inferred; more is `E3028`. A `[` opens type arguments only when its closing bracket is followed by `(` and its first token could begin a type, so an index is never mistaken for one.
- `&+`, `&-`, and `&*` wrap modulo 2^N. `+|`, `-|`, and `*|` saturate.
- Where an expression starts, `&-x` is a reference to `-x` and `&*x` a reference to `*x`. Between two operands they remain the wrapping operators, so `a &-b` is a subtraction.
- Division by zero produces typed `DivisionByZero`; signed minimum divided by `-1` follows checked overflow rules.
- Integer division truncates toward zero. Remainder has the dividend's sign.
- Floating operations follow IEEE 754; equality follows IEEE semantics. Conversions that may lose range or precision require explicit syntax/library operations.
- No implicit numeric narrowing. Widening is allowed only where exact for every source value.

## Failure Semantics

- `Result[T, E]` is the recoverable failure carrier in v1.
- Postfix `?` yields a carrier's payload and returns that carrier's failure from the current function. **Which carrier is meant is read from the function's own declared result, never from the target.** In a function returning `Result`, `Ok(v)?` yields `v` and `Err(e)?` returns `Err(convert(e))`. In a function returning `Option`, `Some(v)?` yields `v` and `None?` returns `None`. One operator serves both because the return type has already said which is meant, so a target that is not that carrier is an ordinary type error rather than a rule of its own. A return type that is neither carrier is `E3011`. A result left unannotated is inferred as `Result`, because the `Ok` and `Err` in such a body are what decide it.
- A `match` whose every failure arm rebuilds the failure it received, in a function carrying that same carrier, is `W3003`: the arms decide nothing the return type had not already said, and `?` is the word for them. A warning rather than an error, because it names a better spelling of working code. An arm that transforms the payload, or that changes carrier, is a decision and is left alone. An arm that only produces the failure as a value counts only when the match stands in result position — a function or closure body's tail, a branch tail standing there, or a `return` operand; elsewhere the value is kept and the function goes on, which `?` would not do, so only an arm that writes `return` counts.
- Panics represent violated internal invariants or explicit `panic`; they are not recoverable domain errors. `panic` has the type `fn(Str) -> Never`.
- Native/host exceptions are translated at unsafe or standard-library boundaries.
- `null` is permitted only inside `unsafe` foreign-interface expressions and must be converted to `Option` or a validated reference before leaving that boundary.

## Ownership and Resource Semantics

- Values are owned by default. Non-`Copy` assignment and by-value argument passing move.
- `&T` is a shared borrow; `&mut T` is an exclusive borrow.
- Prefix `*` dereferences a reference: `*r` has type `T` when `r` has type `&T` or `&mut T`. There is no implicit conversion in either direction, so a value where a reference is wanted must be borrowed and a reference where a value is wanted must be dereferenced. A field or method reached through a reference needs no `*`; `r.field` reads through the borrow.
- Borrows are inferred to the last use within a function and cannot outlive the owner.
- Mutation requires `var`, a mutable record field reached through owned mutable authority, or `&mut`.
- **Places.** A variable, a `mut` field of a place, an element of an array place, and `*r` for an exclusive reference `r` can be assigned; the root must be declared `var` or be reached through a `&mut` parameter, and nothing is written through `&T` (`E3076`–`E3080`). `&mut place` is written only as a call argument, lends the place for that call, and two loans to one call may not overlap (`E3081`, `E3082`). `&mut T` is only the type of a parameter, and no binding, field, result, closure, or type argument holds one (`E3083`, `E3084`). See [[ADR-0022-lending-a-place]].
- Destruction is deterministic at the end of ownership. Types with resource cleanup implement `Drop`; user code cannot call `drop` twice.
- Unsafe code is lexically explicit and cannot suppress move/borrow accounting for safe values.

## Iteration and Control Flow

- `for pattern in expression` binds the pattern at the **element type of what is iterated**, which is decided by the value beside it and never left open. An `Array[T]` yields `T`, a `Str` yields `Char`, a `Set[T]` yields `T`, a `Map[K, V]` yields `(K, V)`, a tuple yields its members' common type, and a sum yields the type its variants carry — which is what makes an `Option[T]` a sequence of nought or one `T`. A tuple or sum whose members disagree is rejected, because one binder cannot hold two types.
- A user type is iterated through `Std.Iter.Sequence`, which is `begin` and `advance`:

  ```pudu
  export trait Sequence[S, T] {
    fn begin(self: &Self) -> S
    fn advance(self: &Self, state: S) -> Option[(S, T)]
  }
  ```

  `begin` answers the state to start from and `advance` answers the next item and the state after it, or `None` when the sequence is finished. The state is **passed rather than mutated**, so a sequence is an ordinary value: two walks of the same value see the same items. A type with no such implementation reports `E3030` at the `for` rather than part way through one.
- The element type a `for` binds over a user type is read from that type's own `advance`, so the type the checker binds is the type the loop actually produces.
- Iterator adapters are lazy; terminal collection/consumption drives them.
- `while let PATTERN = EXPRESSION BLOCK` repeats while a refutable pattern matches. The subject is read again before each turn and the loop finishes the first time it does not match; a subject read once would either match forever or never. Bindings exist in the body alone. Its type is `()` for the same reason every `while`'s is: it can finish without the body running, so a value carried out would exist on some runs and not others. It takes a loop label like any other loop. A syntactically irrefutable pattern is `E1058`.
- `while` reevaluates its condition before each iteration.
- `loop` takes the type of what its `break` statements carry, so a search with no natural end is still an expression: `let found = loop { ... break value }`. A `loop` no `break` leaves does not finish, and its type is `Never`, which stands wherever any type is wanted. A `break` carrying nothing carries `()`.
- `break` and `continue` act on the nearest enclosing loop unless a label names another. A labelled `continue` restarts the loop it names, which skips the remainder of every loop body between it and that one.

## Async and Structured Concurrency

- `async fn` returns a lazy `Task[T, E]`; calling it constructs a cold task value. A declared `Result[T, E]` return supplies those task channels and is not nested inside the task.
- `.await` is legal only inside `async fn` or an async block. The current interpreter evaluates the awaited task deterministically; it does not implement cancellation points.
```ebnf
scope_expr       = "async", "with", "scope", block ;
```

- `async with scope { ... }` creates a structured task scope. A task created inside the scope is registered as a child and cannot outlive it.
- Awaiting a child evaluates and joins it there; a child never awaited is joined when the scope exits, in creation order. A scope may be opened only inside an `async fn`, because joining is an await.
- Leaving a scope by a control transfer joins its children first, so the transfer continues only after the region it left is empty.
- Cancellation state, sibling cancellation, scheduling fairness, worker pools, native threads, and parallel evaluation are not implemented.
- `Send` and `Sync` are checked as structural marker traits, but there is no native concurrent execution boundary yet that can make a full cross-thread safety claim.
- **A program reaches async evaluation by declaring `main` itself `async`.** Calling an `async fn` gives a `Task`, `.await` is legal only inside an `async fn`, and a `Task` is not a `Result` - so a synchronous `main` can call an async function but can do nothing with what it gets back. `export async fn main() -> Result[Int, Str]` is the entry point that can, and its whole-number result is still the exit status.
- `.await` on a `Task[T, E]` yields `T`, not `Result[T, E]`. The failure channel belongs to the enclosing scope, which is what makes a child's failure leave the scope rather than something each await has to unwrap. Writing `task.await?` is therefore a type error: there is no `Result` there to propagate.
- Detached tasks are absent from v1. `task` and bare `spawn` remain reserved.

## Traits and Dispatch

- Traits declare behavior contracts without stored state.
- Implementations are coherent: at least the trait or implementing nominal type must be declared in the current module.
- A type opts into generated implementations with a trailing `derives` clause naming each trait once; `derive Trait for Param: Shape { ... }` defines the strategy and `derive impl Trait for Type` requests one from another module under the orphan rules.
- Types, fields, and variants carry attributes (`@name` or `@name(literal, ...)`), inert data only compile-time code reads.
- Attributes must be declared. `attribute name` or `attribute name(Str, Float, ...)` declares one, optionally `export`ed; `attribute` is a contextual word, special only at a declaration start. Parameter kinds are `Str`, `Int`, `Float` (an integer literal is also accepted), `Decimal`, `Bool`, `Char`, and `Field`; any other parameter type is `E1069`. `Field` is a literal the annotated field takes: it is read against that field's type, and a literal the type cannot hold is `E3105` at the literal. An attribute declaration itself takes no attributes (`E1064`).
  - A use must name a declared attribute, and its arguments must match in count and literal kind: an undeclared name is `E3104` with the nearest declared name as help, a mismatch is `E3105`. Each module keeps its own declarations, so two modules may declare one name with different parameters. A type that derives traits must satisfy the declaration in the module of every derived trait that declares the name (`E3105` otherwise); when none of them declares it, the module's own declaration applies, or else any declaration in reach that accepts it. Two declarations of one name in one module with different parameters are `E3106` at the later one, as is a lifecycle name declared outside `Std.Lifecycle`. Inside a derive definition, `has("name")` or `attributeOr("name", fallback)` on an undeclared name is `E3104`. `attributeOr` reads an attribute declared with one argument and a fallback of its kind, `uniqueName("name")` needs one argument, and `literal("name")` needs a `Field` attribute; a mismatch is `E3105` where the derive is written, whether or not a type uses it.
  - Declaration: `export attribute tag(Str)`.
  - Refused use: `type User = { @tag(1) name: Str }` is `E3105`, since `1` is an `Int` where `Str` is declared.
- A sum type may carry the type attribute `@static_function`, declared by `Std.Mobile.Memo` as `export attribute static_function`. Every argument of one of its constructors must then name a module-level function (E3103, at the argument). A lambda or a local binding is refused, even one holding a module-level function; an import alias does not change the rule.

  Accepted: `@static_function export type Render[K] = | Render(fn(K) -> View)` with `Memo.Render(row)`, where `row` is declared at module level.

  Refused: `Memo.Render(|id: Int| View.Label("row {id}"))` (a lambda), and `let chosen = row` followed by `Memo.Render(chosen)` (a local binding).
- Static dispatch is the default for generic trait bounds. Dynamic dispatch requires an explicit future trait-object form and is not in v1.
- Overlapping implementations and implicit conversions are prohibited.

## Compile-Time and Macro Semantics

- `const` expressions and `comptime fn` execute in a deterministic, resource-limited evaluator with no IO, environment, time, randomness, unsafe, or task operations.
- `comptime` marks a function that may run in that evaluator. A body may directly name other compile-time functions and wired-in constructors, and nothing else; it may be neither `async` nor `unsafe`. The current static check recognizes direct unqualified names only because ordinary function types do not retain `comptime` metadata. Aliased and higher-order calls are therefore not checked transitively. Runtime effect denial still prevents an indirect call from successfully reaching IO, environment, time, randomness, unsafe effects, or tasks during constant folding.
- A compile-time function is an ordinary function too. Runtime code may call it; the marker adds a guarantee rather than restricting where it is usable.
- A module-scope `const` is evaluated when the module is compiled, so a failure in its initializer — division by zero, an exhausted evaluation budget, a constant reading one declared later — is a compile diagnostic rather than something the program discovers when it runs.
- Compile-time evaluation has loop-step and call-depth limits; exceeding either is a diagnostic. The current evaluator has no memory budget.
- v1 macros are hygienic syntax transformers with typed parameters. They cannot access files, network, environment, compiler internals, or arbitrary host code. [[Macro Design]] records why typed parameters were chosen over a token-tree matcher.
- Each parameter declares the syntax it accepts — `expr`, `ident`, or `block` — so a mismatched argument is reported against the call. Arity is exact.
- A call is written `name!(...)`, so expansion is visible without knowing which names are macros. Arguments are parsed before substitution, so an expansion cannot change the grouping the caller wrote.
- Every binding a macro body introduces is renamed at each expansion, so it can neither capture a name at the call site nor be captured by one.
- Expansion is bounded; a macro that expands into itself reports where the expansion started.
- Expanded syntax retains the call-site span used for diagnostics. A complete call-site and definition-site provenance chain is not implemented.
- Macros cannot introduce unhygienic bindings without an explicit future escape hatch.

## Unsafe Boundary

```ebnf
unsafe_block     = "unsafe", capabilities?, block ;
capabilities     = "(", capability, (",", capability)*, ","?, ")" ;
capability       = "raw" | "foreign" | "unchecked" | "null" ;
function_decl    = "unsafe", capabilities?, ... ;
unsafe_type      = "unsafe", capabilities?, type ;
```

- `unsafe { ... }` is the only construct enabling raw pointers, foreign calls marked unsafe, unchecked indexing, or `null`.
- A region names the capabilities it grants. `unsafe(raw) { ... }` grants raw pointer work and nothing else; `unsafe { ... }` with no list is the blanket form and grants all four. Naming them is what makes an unsafe region auditable: a reader sees which invariant is in play without reading the body, and tooling can find every region that does raw pointer work without a whole-program analysis.
- A function may be declared `unsafe`, optionally naming capabilities. A call requires an open region that grants what the declaration asked for: a blanket declaration requires only that some region is open, and a declaration naming capabilities requires each of them.
- **The requirement follows the function, not the spelling.** `Bindings.open`, `B.open` after `import Bindings as B`, and a selected `open` are one function, and each requires what its declaration asked for. The same holds for `comptime`: an imported compile-time function stays one, and an imported ordinary function cannot be called from a compile-time body. Restrictions that stopped at the import were a boundary that held inside a module and dissolved at its edge — and putting bindings in a module of their own is the arrangement [[ADR-0018 Calling a Library Written Elsewhere]] recommends, so the edge was exactly where it mattered.
- **The requirement is part of the function's type**, so it travels with the value rather than with the name. A function stored in a variable, returned, or passed as an argument still asks for what its declaration asked for, and the call is checked wherever it finally happens. The type is written `unsafe(raw) fn(Int) -> Int`, and the blanket form `unsafe fn(Int) -> Int` requires only that some region be open.
- **A parameter must say what it accepts.** `fn(action: fn(Int) -> Int)` takes an ordinary function and refuses one that requires more, because a body written for an ordinary function grants nothing. `fn(action: unsafe(raw) fn(Int) -> Int)` takes one that requires `raw`, and the body must grant it. That is what makes a safe wrapper writable: the wrapper opens one small region, and its own callers need nothing.
- **A trait or implementation member cannot be declared `unsafe`.** So a trait cannot say that a method requires a capability. Write the member ordinary and open the region inside each implementation: callers of the trait then need nothing, which is the same arrangement a safe wrapper makes for a plain function and the one this design recommends regardless.
- **Capability sets match exactly.** A function requiring less does not stand where one requiring more is expected, nor the reverse. Whether a set should be allowed to narrow is what capability variables would answer, and [[ADR-0009-effects-in-the-type|ADR-0009 Effects in the Type]] is where that is settled.
- A function's unsafety is a contract its callers uphold, not a claim about its body. A body that needs nothing unchecked is still a legitimate unsafe function, because the invariant may live in its parameters.
- A region that grants a capability nothing in it used is reported. Unsafe is an audited surface, so a grant that buys nothing is removed rather than kept.
- Unsafe does not disable type checking, ownership of safe values, or lexical initialization checks.
- Public safe APIs wrapping unsafe code must state and enforce their invariants. The current checker cannot prove this through ordinary function parameters until function types carry unsafe capability metadata.
- `null` requires the `null` capability. It has no type until raw pointers exist, so writing it reports which slice will give it one rather than admitting an untyped value.

## Calling a Library Written Elsewhere

```ebnf
foreign_decl     = "export"?, "foreign", string, ("version", string)?,
                   "{", (foreign_type | foreign_callback | foreign_fn)*, "}" ;
foreign_type     = "type", upper_identifier ;
foreign_callback = "callback", upper_identifier,
                   "(", callback_parameter, (",", callback_parameter)*, ")",
                   ("->", type, ("else", literal)?)? ;
callback_parameter = "context" | identifier, ":", "borrowed"?, type ;
foreign_fn       = "fn", identifier, ("symbol", string)?,
                   "(", (foreign_parameter, (",", foreign_parameter)*)?, ")",
                   ("->", ("owned" | "borrowed" | "counted")?, type, ("by", identifier)?)? ;
foreign_parameter = "context", identifier
                  | "out"?, identifier, ":", "owned"?, type, ("by", identifier)? ;
```

`foreign_callback` and the `context` parameter are accepted by
[[Foreign Callbacks and Thread Affinity|ADR-0028]] and stay refused until #876 implements them.

- A `version` on a foreign block is asked of the loader, not verified. Each platform writes a version inside the library's file name — `libcairo.so.2`, `libcairo.2.dylib`, `libcairo-2.dll` — and those spellings are tried before the unversioned ones, since the unversioned name is usually a symlink shipped for building against rather than for running. Naming the version is what lets a binding load on a machine that has the library and not its headers. Nothing checks that what opened is the ABI named.
- `foreign` is contextual: it starts a declaration and is an ordinary name everywhere else, as are `version`, `symbol`, `out`, `owned`, `borrowed`, `counted`, and `by`. Reserving common words to add one declaration form would cost every program that had used them, and a language that charges its own users a rename for a feature has chosen the feature over them.
- A block names the library once, because the library is what its functions share: it is opened once, its version is one fact, and a reader asking what a program reaches outside itself has one place to look. The name is a name the platform is asked for, never a path — a path is a claim about somebody else's machine.
- `"c"` names the C library and resolves to the running program's own symbols. Every platform links it and every platform files it under a different name, so a declaration naming one of those file names would work on one machine.
- A function ordinarily looks up a symbol with the same spelling as its Pudu name. `symbol "ExactName"` maps an idiomatic local value name to the exact exported symbol when the library's naming convention cannot be written as a Pudu value identifier. The mapping changes only lookup; calls, release declarations, and editor features use the local name. An empty symbol is refused.
- The types that may cross are stated: `Int8` `Int16` `Int32` `Int64`, `UInt8` `UInt16` `UInt32` `UInt64`, `Float32` `Float64`, `Bool`, `Str`, `Bytes`, `()`, and an opaque handle type declared by the same block. These are the language's own types, so a foreign signature is an ordinary signature and a caller passing the wrong width or handle kind is told so by the ordinary checker. `()` is a result only, since there is no void value to place in an argument. A function may declare at most 32 arguments. Anything else is refused at the declaration, which is the point of stating the list. A parameter may also be `Option` of one of those declared handle types: `None` crosses as a null pointer and `Some` as the handle's address, which must still be live (#935). Results and record fields may not be `Option`; an absent result answers through an `out` slot.
- A record whose scalar or `Str` fields cross may cross by value, in the order its declaration writes the fields. It is an ordinary Pudu record, declared beside the foreign block that names it. At most 32 fields, and a record may hold records: validation enumerates the scalar leaves in declaration order, but the native bridge preserves the declared aggregate nesting when it asks the platform for offsets, alignment, and call classification. Flattening the nested shape is not ABI-equivalent. A record reached from inside itself has no finite layout and is refused where it is written, as are a `()` field and an opaque-handle field. A handle stays top-level because that is where its liveness lease and owned-result release are enforced. Where a field sits inside one is the platform's answer, asked for rather than calculated. `Str` is UTF-8 in direct and record positions; invalid returned bytes and nought text addresses are runtime refusals rather than replacement text or unit.
- `Bytes` crosses as the address of the run it names, for the length of the call and no longer. It is lent rather than copied, the library reading storage the value already had, which is what makes handing over a large run cost nothing. Its length travels as an ordinary argument because in C it is one: a run of bytes carries no terminator, so a library is told how far to read the way its other callers tell it. The library may only read: a value that changed underneath the program would falsify every comparison and hash already taken from it. `Bytes` is not admitted as a result, a run the library allocated needing a length and a release that no declaration can yet write, and not as a record field, because a borrowed run is not one scalar or nested aggregate member of a by-value C record.
- `Str` crosses as bytes ending in a nought, copied for the call and freed after. Text containing a nought is refused, because the other side reads to the first one and would see less than the text says.
- An integer that does not fit the width it crosses as is refused rather than wrapped. Silent wraparound at this boundary is how a program calling a library keeps running with a value it never computed.
- `out name: T` is a parameter the library writes rather than reads. It occupies a native argument position and not a Pudu one: the caller supplies no value for it, the boundary supplies the storage, and what the library left there comes back beside the result. A function with any output slot answers one tuple whose first member is the declared native result — present even when it is unit, so adding a status later moves no slot — and whose rest are the slots in source order. A pointer-shaped slot, which is `Str` or an opaque handle, answers `Option`, because null is an absence a pointer really carries. A scalar or record slot answers its own type: a written zero and an unwritten cell leave the same bytes, so an absence there would be invented rather than observed, and the declaration's assertion is what stands. A slot may hold only what already crosses; `()` is refused as a slot for the same reason it is refused as an argument. Ordinary parameters and slots together are the 32 the bridge accepts.
- `owned T by release` is admitted only when `T` is an opaque type declared by the block, and is written on a result or on an output slot. `owned` on a parameter the caller supplies is refused — the value was already theirs and passing it transfers nothing. A release may not declare slots. The release must be declared in that block with exactly one `T` parameter and a unit or fixed-width integer result. Implicit release discards the status. The runtime refuses a null handle result and refuses an already released or unowned handle before entering foreign code.
- `counted T by release` is the third: the result is another reference to something the library counts, and owes its own release even when an existing reference is the same address. `cairo_reference`, `g_object_ref`, `CFRetain` and `AddRef` all return the pointer they were given, so a boundary keyed on the address would either refuse the second reference or drop one the program still holds. Each reference is a claim of its own, releases once, and is released at teardown if the program did not. A counted result naming no release is `E3075`. Nothing checks that a type is counted by every function that returns it; declaring one owned in one place and counted in another is a mis-declaration this side cannot see.
- `borrowed T` is the other half of a handle result: the library keeps what it returned — a default font, the text of a last error, the surface a context draws to — and nothing on this side releases it. It is claimed by no store, leased by no call, released at no teardown, and refused before native code if it is passed to the release its handle type declared. Handing one to some other foreign function that happens to free it is an ordinary unsafe call, exactly as it is for an owned handle: a function is a release because a `by` clause named it, not because of what it does. A handle result must say which it is; saying neither is `E3066`, because an address does not say, and guessing leaks or frees something still in use. Naming a release for a borrowed result is `E3074`. Whether a borrowed value outlives what owns it is not checked, and is an assertion of the same kind as every other one inside `unsafe(foreign)`. A handle *slot* must still be owned.

- `callback Name(...)` declares a callback type: a C function pointer whose context pointer sits where the bare word `context` stands, exactly once. Its parameters are fixed-width integers, floats, `Bool`, `Str`, records, or `borrowed` handles of a type the block declares. Its result is `()`, a fixed-width integer, a float, or `Bool`; a non-unit result names with `else literal` what the library receives when an invocation does not complete, because a guessed zero means "continue" to many libraries. `Name` is also the Pudu type of a registration: `Name(f)` registers a function of the matching ordinary, synchronous, non-failing type, and `unregister()` ends it. A foreign parameter of callback type crosses the function pointer, and `context name` crosses that parameter's context at its own position; both occupy native positions, and together they take one Pudu argument, the registration. `callback` and `context` are contextual words.

- Every call needs the `foreign` capability. The signature is an assertion by whoever wrote it that nothing can check — a wrong width is not a diagnostic, it is a corrupted stack — and `unsafe` is where this language already says a thing is asserted rather than proved.
- A foreign call is an effect, so a `comptime` body cannot make one: a constant is folded while the compiler runs, and what a program compiles to must not depend on what was installed on the machine that compiled it.
- A library written in C++ is reachable through the surface it exports as `extern "C"`, and not otherwise. Its symbol names encode its parameter types and differ between compilers, a method needs an object whose layout its compiler decided, a template exports nothing until something instantiates it, and an exception crossing the boundary is undefined. [[ADR-0018 Calling a Library Written Elsewhere]] states this at length.

## Copy Eligibility

- `Copy` is a compiler-controlled marker used by ownership checking, not an ordinary trait that user code may implement manually.
- Integer, floating, boolean, character, unit, and shared-reference values are `Copy`. Mutable references, owning pointers/handles, and values with `Drop` are not.
- Tuples, fixed arrays, and declared aggregates are `Copy` exactly when every stored component is `Copy` and the aggregate has no `Drop` implementation or resource identity.
- Generic aggregate copying requires a `Copy` obligation for each type parameter reachable through a copied field. Failure to prove eligibility keeps the value move-only.

## Formatting Constitution

- Official formatting uses two-space indentation, braces on declaration/control lines, trailing commas for multiline lists, and one declaration per logical block.
- Semicolons are not part of canonical syntax; newlines and braces delimit statements.
- Imports sort lexically and group standard-library before project modules.
- Formatter output is idempotent and is the only supported style for committed Pudu code. `pudu fmt` implements it, and `pudu fmt --check` is a repository gate. It works from the token stream, so it can only move whitespace: the tokens it emits are the tokens it read, and it never joins or splits a line, because a newline here delimits a statement.

## Prohibited Patterns

- No implicit nullability, numeric narrowing, exception leakage, wildcard imports, top-level execution, detached tasks, or ambient global mutation.
- No parser feature whose static and dynamic semantics are unspecified in [[architecture/SEMANTICS]].
- No optimization may alter checked overflow, destruction order, left-to-right evaluation, failure propagation, or structured task joins.

## Senior Definition Needed

- `comptime` is carried by name rather than by type, so what a fold may reach has two lines of defence rather than one. A declared function that cannot fold is refused where it is called, early and with a diagnostic naming it. Anything else a compile-time body calls — a parameter, a local, a function it was handed — is left to the fold, which refuses an effect at the point it happens. Refusing those statically bought no guarantee and made higher-order compile-time code unwritable. Unsafe capabilities are in the type and have no such gap.
- Macro repetition syntax remains open. [[Macro Design]] records the reason: `Array` values and compile-time functions may already cover what repetition exists for elsewhere, and a syntax added first would be the one every use is then forced through.

## Referenced by

[[grammar/_MOC]] · [[Foreign Callbacks and Thread Affinity]] · [[Pudu Module]] · [[Pudu Type]] · [[Ownership]] · [[architecture/SEMANTICS]] · [[Standard Library]] · [[FMCF Workflow]] · [[Token]] · [[2026-08-21-frontend-foundation]]
