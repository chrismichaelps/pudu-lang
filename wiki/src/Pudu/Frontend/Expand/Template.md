---
type: module
path: "@root/src/Pudu/Frontend/Expand/Template.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, deep, expand]
aliases: [Expand Template]
---

# Expand Template

## Purpose

Evaluate compile-time `template` declarations (with optional default parameters), `type B extends A = { ... }` flat record extensions, versatile `extends` bounds on generic functions and types (`fn f[T extends ...]`, `fn f[A, B extends A]`, telescopic `fn f[A, B extends { owner: A }]`, `type Box[T extends ...]`), `T without { ... }`, `T only { ... }`, `A & B` record intersection, `typeof`, `T extends P ? A : B` conditional types with generalized `infer` / constrained `infer` / repeated `infer`, `{ for K in keyof T => ... }` comprehensions, and built-in standard templates (`Partial`, `DeepOptional`, `DeepRequired`, `MakeOptional`, `MakeRequired`, `Readonly`, `Mutable`, `FieldOf`, `Merge`, `OmitNever`, `DeepOmit`, `DeepPick`, `ReturnType`, `Params`, `WrapOption`) into standard Pudu `RecordDefinition`, `SumDefinition`, `AliasDefinition`, and monomorphic `FunctionDeclaration` nodes before name resolution.

In a field comprehension, `T[K]` in the value is replaced everywhere a type can appear, including inside template expressions such as conditionals, merges, `only`/`without`, record shapes, `infer` bounds and spreads.

The current field's type is held under a name that carries the comprehension's key (`[K]` for `T[K]`) in a scope of its own, and that scope is read without the template's bindings. A comprehension nested inside another, over a different key `J`, holds its field type as `[J]`, so both field types stay in scope in the inner value. A field typed by a caller's `T` is therefore not confused with the template's `T`, and the replacement is a name lookup rather than a copy of the field's type text.

## Interface

```haskell
collectExportedTemplates :: Module -> Map Text Template
collectExportedTypes :: [Located Declaration] -> Map Text TypeDeclarationValue
expandTemplates :: Module -> (Module, [Diagnostic])
expandTemplatesWith :: Map Text Template -> Module -> (Module, [Diagnostic])
expandTemplatesWithImports :: Map Text Template -> Map Text TypeDeclarationValue -> Set Text -> Set Text -> Module -> (Module, [Diagnostic])
collectRefinements :: Module -> Set Text
```

## Governance

- **Memoized and fuel-bounded:** Template instantiations are cached by `(name, args)` in a strict `Map` and bounded by `templateExpansionLimit = 64` so evaluation is linear and always terminates.
- **Cycle-safe:** Active recursive type names are tracked in a `Set Text`; self-references inside `DeepOptional` / `DeepRequired` stay intact rather than looping infinitely.
- **Mutability invariance:** `extends` checks treat `mut` field requirements as invariant (requiring an actual `mut` field of exact type) and immutable requirements as covariant.
- **Checked keys & collisions:** `extends` rejects colliding fields (`E1070`); `only`/`without` reject unknown keys (`E1071`); unsatisfied `template` `extends` guards report `E1072` at the call site; invalid `ReturnType`/`Params` targets report `E1073`.
- **Clean stripping:** After expansion, `TemplateDeclaration` nodes are removed from `moduleDeclarations` so every downstream phase sees only standard Pudu declarations.
- **Plain nominal aliases stay aliases:** An `AliasDefinition` whose target is a `NamedType` not in `envTemplates`, `envExtTypes`, or built-in templates stays an alias (expanding only its type arguments) rather than unfolding into a new nominal `RecordDefinition`, while template algebra (`only`/`without`/`Partial`/etc.) instantiates generic record declarations (`Box[Int]`) on demand.
- **Telescopic template defaults:** Template default arguments (`template Pair[A, B = A]`) are evaluated left-to-right with earlier parameters already bound in scope.
- **One report per place:** A diagnostic at one place is reported once, even when a condition there is answered for every field of a record. A diagnostic identical to one already reported is dropped.
- **Exported template privacy:** An `export template` that references a private local `type` declaration reports `E1071` at the declaration with help suggesting `export`, rather than failing inside every importer.

## Shape-bounded functions

A use of `fn f[T extends ...]` names its type argument, `f[User]`, and becomes a copy of the function for that type. The use is found in every position through [[Syntax Rewrite]], and brackets after the name are read as a type argument where the parser took them for an index.

- A copy is named before its body is expanded, so a recursive call finds it.
- A name a parameter, a statement or a pattern binds hides the function in what that binding covers. A copy's body sees the module's functions, whatever the caller binds.
- A use without its type argument is `E1072`, whose help shows what to write.
- `checkAtBound` makes a copy of each function for its own bounds, so the body is checked where it is written, used or not. It runs once, after every declaration of the pass is resolved.
- No such copy is made when a parameter has no `extends` bound, has a trait bound beside it, or has a bound with something left to match (`_`, `infer`), or when the function has a `where` clause. No single type stands for those parameters, so the body is checked for the types it is used with.

`copiedAtUse` says whether each use of a declaration becomes a copy. The compiler keeps those declarations as written for [[Doc Index]]. A copy is private and carries no attributes, so a lifecycle written on the declaration is reported once, for the declaration.

### Across modules

`collectShapeFunctions` gives the functions a module exports as written, and the import pass receives them by the name each import gives, `nameOf` or `Shapes.nameOf`. [[Template Hygiene]] has already made what they read resolve in their own module, so the copy an importer makes means what it meant there.

A type bounded by a shape travels the same way: `collectExportedTypes` gives it with the other exported types, and the import pass sets it apart by its bound, so `Box[User]` in an importer is the record or sum its declaration describes for `User`.

- `checkExportedReach` reports `E1071` where an exported function or type reads a private name of its module, or a function uses a macro, which is expanded only where it is declared. The report is at the declaration, not in each importer.
- `shapeAmbient` holds the names left to the language, such as `print`. A module that declares one of them gets `E1072` at the call, because the copy would read the module's own.
- The copy has no type parameters, so it has no `where` clause either. Its body is checked for the types themselves.

Grill Log, #1452:

- **Q:** Why copy the function into the importer rather than compile it once in its own module? **A:** The type it is used for is the importer's, and a module cannot depend on the modules that import it.
- **Q:** Why must a private name it reads be exported? **A:** The copy is compiled among the importer's names and reads its module as any importer does. An exported template has the same rule.

## Import-layer deferral

`expandTemplates` is the local pass in the frontend. It runs before the `export template` declarations of imported modules are known, so it first computes the module's import-layer names: selectively imported items (`import Std.Types { Pick }` contributes `Pick`) and `Qualifier.` prefixes for whole-module imports (`import Std.Types.Record as Rec` contributes `Rec.`).

When a declaration's expansion reaches one of those names, the state monad marks it deferred. This check happens in `evalNamedType` and applies only when no local type shadows the name. `deferrable` then rolls back everything that declaration produced (diagnostics, hoisted records, specialized functions), and the declaration stays as written. Dependents defer transitively because the type table keeps the raw definition.

If any declaration was deferred, local `template` declarations and `extends`-generic types and functions are kept in the output so the import pass can apply them. `expandTemplatesWithImports` runs with the imported templates and types and resolves everything. `hasPendingTemplateWork` tells the program pass to run even when the module imports no templates, so a misspelled import still yields its diagnostic.

Specialized `__PuduExt_` function indices start after the ones already in the module (`stHoistedFnBase`), mirroring `__PuduTemplate_` hoisting, so a second pass cannot collide.

Invariant: every template diagnostic is reported exactly once, by the pass that can resolve the declaration.

## Refinement construction

A refinement type (`type Port = Int where self >= 1 && self <= 65535`) can be built only through its generated `tryPort(...)` constructor. A record literal or record update of a refinement type reports `E1075`, with help that names `tryPort(...)`, or `Net.tryPort(...)` for a qualified import.

`checkRefinedConstruction` walks every expression of the declarations as written (`declarationExpressions` from `Pudu.Frontend.Syntax.Walk`, so `if`, `match`, blocks and closures are covered). It runs before expansion, so the `try` constructors generated by this pass are never inspected. Local refinement names come from `RefinedDefinition` declarations. `collectRefinements :: Module -> Set Text` returns every refinement type a module declares, of any visibility, before expansion lowers them to plain records. `expandTemplatesWithImports` takes a fourth set argument, the module's own refinement types, which the local pass has already lowered to `{ value: Base }` records. Reading `.value` and pattern matching are unchanged.

## Shape naming

- **Exported names are hygienic.** Exported templates and types arrive at importers with their names already bound to the declaring module ([[Template Hygiene]]). `qualifyTypeDecl` was removed, because hygiene covers the type references it used to qualify and also template references.
- **Shapes keyed by content.** `hoistRecord` keys each nested record shape with [[Shape Key]]'s `recordKey`, which carries no source positions. Before that change, one shape written in two template bodies received two keys and so became two types. The key lookup now returns a seeded name before generating a new one.
- **Settling pass.** `settleShapeNames` reruns expansion until every nested shape whose key matches the first top-level non-generic record declaration is named by that declaration. Refinement types are excluded. The number of rounds is bounded by the number of such declarations.
- **Refinements never own a shape.** `settleShapeNames` takes the refinement set and never lets those names name a generated shape.
- **Declarations keep their identity.** A written declaration is never renamed. Only a generated shape takes a declared name.
- **Effect.** `type Errs = FieldErrorMap[Model]` names the `errors` field of `FormState[Model]`, so a program can build a `FormState`, `Split`, `TypedRoute`, or `Envelope` value with the field types it names.
- **Invariants.** A declared record names every nested occurrence of its shape, every returned name is declared with that shape, equal shapes anywhere in a module receive one name, and generated names are distinct.

## Deep templates

`DeepOptional`, `DeepRequired`, `DeepReadonly` and `DeepMutable` walk every record reachable from their argument, through record fields, tuples, `Array[...]` and `Option[...]` alike, and stop at a named record they are already inside. A field whose type is `Array[Item]` reaches `Item` as well, so `Item`'s fields become optional or required in every position where the array appears, the same as for a whole `Array[Item]` argument. Each field is wrapped in `Option` once: `Option[Str]` stays `Option[Str]`. `DeepOptional[DeepOptional[T]]` equals `DeepOptional[T]`, and `DeepRequired[DeepOptional[T]]` gives back `T` when `T` has no `Option` field. Both carry the set of named records they are already inside, seeded from the template's argument. A field or array element naming one of those records closes a cycle and is left as written: `DeepOptional[Menu]` with `type Menu = { title: Str, kids: Array[Menu] }` gives `kids: Option[Array[Menu]]`, and `DeepRequired` on `parent: Option[Node]` inside `Node` gives `parent: Node`. The walk is `deepSeed` / `deepEnter` in `Template.hs`. Regression coverage in `test/Pudu/Frontend/DeepTemplateSpec.hs` ([[Deep Template Spec]]).

- Built-in names are read from [[Builtin Templates]]; this module holds no list of them.

## Grill Log

- **Q:** Why check the body at the bound itself? **A:** A bound satisfies itself, and every type it admits has at least its fields with the same types. So a body is right for all admitted types exactly when it is right for the bound. Both directions were proved apart from this repository, together with the converse case: checking only the types a program uses accepts a body that reads a field the bound never promised (#1452).
- **Q:** Why not import a shape-bounded function here too? **A:** Its copy lives in the importing module and may call private functions of the declaring one. That needs a rule for names of values across modules, so it is left open in #1452.
- **Q:** Why not infer the type argument? **A:** The copy is made before names are resolved and types are known, because the shape decides which declarations the module has. The message says what to write.

- **Q:** Why must a field's array element be reached? **A:** Otherwise `DeepOptional[{ items: Array[Item] }]` and `DeepOptional[Array[Item]]` disagree about `Item`, and the round trip back to `T` fails for records holding arrays of records. Refs #1157.
- **Q:** How does a deep template end on a record that contains itself? **A:** It carries the named records it is inside; a reference back to one stays as written.
- **Q:** Why was `qualifyTypeDecl` removed rather than extended? **A:** Hygiene rewrites every name a declaration resolves, for templates as well as types, so the narrower type-only rewrite had nothing left to do. Export rewriting now lives in [[Template Hygiene]]. _Rejected:_ keeping both rewrites, which would apply the same qualification twice.
- **Q:** Why name nested shapes after declarations? **A:** See [[Shape Key]]. Records are nominal, so a generated shape takes a declared name only when the declared shape is the same, and no declaration is renamed.
- **Q:** Why expand templates before resolution instead of during type checking? **A:** Expanding into standard `RecordDefinition` / `SumDefinition` / `AliasDefinition` guarantees 100% parity across resolution, type checking, ownership, exhaustiveness, module interfaces, the interpreter, and the C11 native backend with zero runtime overhead. _Rejected:_ carrying unexpanded template nodes into Core IR or C11 emission.
- **Q:** Keep `Partial` idempotent? **A:** Yes; `wrapOption` leaves `Option[T]` unchanged so `Partial[Partial[T]] == Partial[T]` across both `Record` and `Sum` variants.
- **Q:** Why did `Pick[User, #{id}] & Seen` report E1070 while `Overwrite` worked? **A:** The local pass evaluated the `&` before the import layer supplied `Pick`, so its operand was an unresolved name; `Overwrite`'s `&` lives inside the imported body. Resolution: defer declarations that reach import-layer names, per declaration, with state rollback. _Rejected:_ deferring whole modules (exported types would leave unexpanded) and patching each operator's fallback (misses `Partial`, which silently dropped its wrapper).
- **Q:** Why does the import pass need the module's own refinement names? **A:** The local pass lowers `type Port = Int where ...` to a plain record, so in the import pass it looks like an ordinary record and could name a nested shape such as `Envelope`'s `{ value: Int }` meta, making the refinement constructible without its check.
- **Q:** Why check construction in the expander rather than the type checker? **A:** The expander is the last layer that still knows a type is a refinement; after lowering it is an ordinary record, and importers receive it lowered. _Rejected:_ a marker attribute on the lowered record, because attributes must be declared, so a synthetic one would itself be an error.
- **Q:** Where is `T[K]` replaced inside a field comprehension's value? **A:** Everywhere a type can appear: named-type arguments, references, tuples, function types, and inside template expressions — a conditional's subject, pattern and both branches, a merge, `only`/`without` targets, record-shape fields, an `infer` bound and a spread. A nested comprehension that rebinds the same key keeps its own `K`. Refs #1160.
- **Q:** How does a `mut` field in a conditional-type record pattern match? **A:** A `mut` requirement matches only a `mut` field, and the field's type must have exactly the pattern's shape: `infer` binds the field's type, `_` accepts it, a record pattern must name exactly that record's fields with the same `mut`, generic arguments, tuples and function types compare position by position, and a bare name must be the same type (or the exact type a template parameter is bound to). A `mut` field is invariant, so no width or subtype step is allowed under it. Refs #1163.
- **Q:** Why do deep templates enter tuples, `Option[...]` and `Array[...]`? **A:** A record inside any of them is reachable from the argument, and "deep" means every reachable record; stopping at the wrapper made `DeepOptional` and `DeepRequired` disagree and left `mut` fields inside `DeepReadonly`. The same cycle guard applies, so a record that refers back to itself through a tuple, `Option` or `Array` ends there. Refs #1168.
- **Q:** What names a `RouteParams` field? **A:** The identifier after `:` (letters, digits and `_`, not starting with a digit); the rest of the segment is literal text, so `:name.json` names `name` and `:x:y` names `x`. A segment with no identifier after `:` adds no field. _Rejected:_ taking the whole segment, which made field names no record literal or field access can write. Refs #1169.
- **Q:** What does `CamelKeys` do with underscores at the start or end of a name? **A:** It keeps them as written; only an underscore run between two characters is removed, and the next letter is capitalized. `_id` stays `_id` and `user__id` becomes `userId`. _Rejected:_ capitalizing after every underscore, which turned `_id` into `Id`, a field name that cannot be declared (E1012). Refs #1170.
- **Q:** How is an unknown key in `only`/`without` on a sum reported? **A:** As `unknown variant` in a sum type, with help pointing at the declared variants; a record's unknown key stays `unknown field`. Refs #1171.

## Open parameters in conditions (#1269)

A template condition (`T extends P ? A : B`), a comprehension filter (`when T[K] extends P`) and a `match` arm are answered during expansion. When a compared type holds a parameter that is still open (of the function, type, trait or implementation around the use, or `Self` in a trait), the names of those open parameters are carried as `envOpen`, and `envRelaxed` records whether an open parameter answers every pattern. `answerPattern` is the one place that decides, with three results: matched, refused, or undecided. A match found with the parameter standing for itself holds for every type it can stand for, so it is matched. A refusal holds only if a second match, run with `envRelaxed` set, also refuses; in that relaxed match an open parameter answers every pattern and equals every type. Any other result is undecided and reports `E1078`. `Option[T] extends Option[infer U]` is matched, `Option[T] extends Array[_]` is refused, and `T extends Int` inside `fn f[T]` is undecided.

`Self` is open only in a trait. In an implementation it is the type the implementation is for. The
implementation branch of `expandAllDecls` sets `envSelf` to the implementation's target, and
`evalType` binds `Self` to that target with `bindSelf` before it evaluates any template type in the
implementation. `bindSelf` sets both the value and its syntax under `Self`, so the template reads the
target. A parameter the target holds stays open, and a condition that compares it is answered as
before. Signatures keep the `Self` they were written with, because the binding exists only while a
template is evaluated.

Grill Log, #1269:

- **Q:** Why not answer no when the parameter's name differs from the pattern? **A:** The caller may pass exactly the type the pattern names, and the signature would then say the other branch. _Rejected:_ carrying the condition into the checker, which would make every type comparison depend on template expansion.
- **Q:** May the field's type be substituted into the comprehension value as text? **A:** No, because the field's type was written in another scope, the record where it is declared, so its names would resolve against the template's bindings and a caller's `T` would be read as the template's `T`. The type is held under its own name and read without the template's bindings. Refs #1269.
- **Q:** Why bind `Self` where a template is evaluated rather than rewriting the signatures? **A:** Resolved 2026-12-24. A signature keeps the `Self` it was written with, so the declared surface and the diagnostics that quote it read as written. The binding is needed only while a template in the implementation expands, so it is set there and nowhere else. _Rejected:_ replacing `Self` in each signature, which would change the text the program reports for every method.

## Referenced by

## Nominal generic conditional matching

When a `ConditionalTypeExpr` checks a type parameter bound to a generic nominal application (such as `Channel.Channel[T]`), `matchTypePat` falls back to `envArgSyntax` when the evaluated value expanded into a record and compares nominal heads by declaration identity (`locatedSpan (typeName td)`), so import aliases and hygiene-qualified references resolve to the same generic head.

## Rest and reference patterns (#1267)

- A tuple pattern in a template condition may hold one `..infer R`. It binds the elements that the patterns before and after it leave, and it may bind none. The split is described in [[Expand Template Rest]]. A rest of one element is compared as that element, except by a tuple pattern or `infer`. A repeated `infer` name in a tuple pattern compares its two bound types for equality, so `(infer A, ..infer A)` matches `(Int, Int)`. See [[Expand Template Rest]].
- A pattern `&(P)` matches a reference whose `mut` agrees with the reference's own `mut`, and then matches the referenced type against `P`.
- An `infer` name hides a template parameter of the same name everywhere in the chosen branch, so the branch sees the inferred type.
- `FieldOf` accepts a field whose type is a record, so lookups nest.

Grill Log, #1267:

- **Q:** Why does an `infer` name hide a parameter instead of conflicting with it? **A:** The branch is written against the inferred type, so the parameter it shadows is not the one the branch means. _Rejected:_ reporting a duplicate name, which rejects a condition that is well formed.

## Match arm names (#1290)

`openExpanded` opens a template's `match` through `matchArms`, which tries each arm in order with `matchTemplateArm`. An arm's type name is bound to what that arm matched:

- `Record(R)` and `Sum(S)` bind the declared record or sum itself, so `R` keeps the declared type and its fields are not spread into the arm.
- `Option(U)` and `Array(U)` bind the element type.
- `Fn(P, R)` and `AsyncFn(P, R)` bind the parameters as a tuple and the result.
- A plain name binds any type. `case _` takes any type and binds nothing.

A name an arm binds hides a template parameter of the same name in that arm only. A type no arm takes is `E1079`, reported at the `match`. The names are parsed by [[Parser Declaration Template]].

Grill Log, #1290:

- **Q:** Should a type no arm takes be left as an invalid type in silence? **A:** No, it is `E1079`. A silent invalid type would surface later as an unrelated mismatch at a use site.
- **Q:** Should an arm bind the record's fields rather than its name? **A:** No, the name keeps the declared type. Binding fields would make the arm's type a fresh shape that no declaration names, so it could not be passed where the record is expected.

[[src/Pudu/Frontend/_MOC]] · [[ADR-0034-templates-and-extends]] · [[Parser Declaration Template]] · [[Template Hygiene]] · [[Shape Key]] · [[Deep Template Spec]] · [[Expand Template Rest]] · [[Template Pattern Spec]]

## Mistakes in a template as written (#1257, #1268, #1270)

A template is checked where it is written, whether or not anything uses it. A name declared twice is
`E2001`. A name with no meaning is `E2011`. A trait named in `extends` is `E1081`. The per-name
judgement is in [[Expand Template Written]].
