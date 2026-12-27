---
type: module
path: "@root/src/Pudu/Frontend/Syntax/Tree.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.56
depth_status: MEDIUM
coupling: 2.0
interface_stability: 1.0
tags: [module, medium]
aliases: [Syntax Tree]
---

# Syntax Tree

## Purpose

Own the mutually recursive, recovery-capable, untyped syntax data for the whole surface language: `Module`, `Import`, visibility and binding kinds, every declaration form, generic parameters and constraints, type syntax, function bodies, blocks, statements, literals, patterns, match arms, expressions, attributes, derive declarations and requests, and compile-time loops.

## Interface

### Signatures

```haskell
data Module = Module
  { moduleSpan :: !Span, moduleName :: !(Located ModuleName)
  , moduleImports :: ![Located Import], moduleDeclarations :: ![Located Declaration] }
data Import = Import
  { importModule :: !(Located ModuleName), importAlias :: !(Maybe (Located Text))
  , importItems :: ![Located Text] }
data Visibility = Private | Exported
data BindingKind = Immutable | Mutable | CompileTime
data Declaration
  = BindingDeclaration !Visibility !BindingKind !(Located Text)
      !(Maybe (Located TypeSyntax)) !(Located Expression)
  | FunctionDeclaration !Function
  | TypeDeclaration !TypeDeclarationValue
  | TraitDeclaration !Trait
  | ImplDeclaration !Impl
  | MacroDeclaration !Macro
  | DeriveDeclaration !Derive
  | DeriveImplDeclaration !DeriveRequest
  | ForeignDeclaration !Foreign
  | InvalidDeclaration
data Foreign = Foreign
  { foreignVisibility :: !Visibility, foreignLibrary :: !(Located Text)
  , foreignVersion :: !(Maybe (Located Text)), foreignTypes :: ![Located Text]
  , foreignCallbacks :: ![Located ForeignCallback]
  , foreignFunctions :: ![Located ForeignFunction] }
foreignCallbackNames :: Foreign -> [Located Text]
data ForeignCallback = ForeignCallback
  { foreignCallbackName :: !(Located Text)
  , foreignCallbackParameters :: ![Located ForeignCallbackParameter]
  , foreignCallbackResult :: !(Located TypeSyntax)
  , foreignCallbackFallback :: !(Maybe (Located Literal)) }
data ForeignCallbackParameter
  = ForeignCallbackContext
  | ForeignCallbackArgument !(Located Text) !Bool !(Located TypeSyntax)
data ForeignFunction = ForeignFunction
  { foreignName :: !(Located Text), foreignSymbol :: !(Maybe (Located Text))
  , foreignParameters :: ![Located ForeignParameter], foreignResult :: !(Located TypeSyntax)
  , foreignResultBorrowed :: !Bool, foreignResultCounted :: !Bool
  , foreignReleasedBy :: !(Maybe (Located Text)) }
data ForeignParameter = ForeignParameter
  { foreignParameterName :: !(Located Text), foreignParameterContext :: !Bool
  , foreignParameterType :: !(Maybe (Located TypeSyntax)), foreignParameterOut :: !Bool
  , foreignParameterOwned :: !Bool, foreignParameterReleasedBy :: !(Maybe (Located Text)) }
data Function = Function
  { functionVisibility :: !Visibility, functionAsync :: !Bool
  , functionUnsafe :: !(Maybe [Located Capability]), functionComptime :: !Bool
  , functionName :: !(Located Text), functionTypeParams :: ![Located TypeParam]
  , functionParameters :: ![Located Parameter], functionReturn :: !(Maybe (Located TypeSyntax))
  , functionConstraints :: ![Located Constraint]
  , functionBody :: !(Maybe (Located FunctionBody)) }
data TypeParam = TypeParam
  { typeParamName :: !(Located Text), typeParamArity :: !Int
  , typeParamBounds :: ![Located TypeSyntax] }
data Constraint = Constraint
  { constraintSubject :: !(Located Text), constraintBounds :: ![Located TypeSyntax] }
data TypeDeclarationValue = TypeDeclarationValue
  { typeVisibility :: !Visibility, typeAttributes :: ![Located Attribute]
  , typeName :: !(Located Text), typeTypeParams :: ![Located TypeParam]
  , typeDefinition :: !(Located TypeDefinition), typeDerives :: ![Located TypeSyntax] }
data TypeDefinition
  = RecordDefinition ![Located FieldDeclaration] | SumDefinition ![Located Variant]
  | AliasDefinition !(Located TypeSyntax) | InvalidDefinition
data FieldDeclaration = FieldDeclaration
  { fieldMutable :: !Bool, fieldAttributes :: ![Located Attribute]
  , fieldName :: !(Located Text), fieldType :: !(Located TypeSyntax) }
data Variant = Variant
  { variantAttributes :: ![Located Attribute]
  , variantName :: !(Located Text), variantPayload :: !VariantPayload }
data VariantPayload
  = UnitPayload | TuplePayload ![Located TypeSyntax] | RecordPayload ![Located FieldDeclaration]
data Trait = Trait
  { traitVisibility :: !Visibility, traitName :: !(Located Text)
  , traitTypeParams :: ![Located TypeParam], traitConstraints :: ![Located Constraint]
  , traitMembers :: ![Located Function] }
data Impl = Impl
  { implTypeParams :: ![Located TypeParam], implTrait :: !(Located TypeSyntax)
  , implTarget :: !(Located TypeSyntax), implConstraints :: ![Located Constraint]
  , implFunctions :: ![Located Function] }
data Parameter = Parameter
  { parameterName :: !(Located Text), parameterType :: !(Maybe (Located TypeSyntax))
  , parameterDefault :: !(Maybe (Located Expression)) }
data TypeSyntax
  = NamedType !ModuleName ![Located TypeSyntax] | DynamicType !ModuleName
  | ReferenceType !Bool !(Located TypeSyntax)
  | TupleType ![Located TypeSyntax] | FunctionType !Bool ![Located TypeSyntax] !(Located TypeSyntax)
  | UnitType | InvalidType
data FunctionBody = BlockBody !(Located Block) | ExpressionBody !(Located Expression)
data Block = Block
  { blockStatements :: ![Located Statement], blockResult :: !(Maybe (Located Expression)) }
data Statement
  = DeclarationStatement !(Located Declaration) | ExpressionStatement !(Located Expression)
  | ReturnStatement !(Maybe (Located Expression))
  | BreakStatement !(Maybe (Located Text)) !(Maybe (Located Expression))
  | ContinueStatement !(Maybe (Located Text)) | InvalidStatement
data Pattern
  = WildcardPattern | BindingPattern !(Located Text) | LiteralPattern !Literal
  | RangePattern !Literal !Bool !Literal | TuplePattern ![Located Pattern]
  | ConstructorPattern !ModuleName ![Located Pattern]
  | RecordPattern !(Maybe ModuleName) ![Located FieldPattern] !Bool
  | AlternativePattern ![Located Pattern] | InvalidPattern
data FieldPattern = FieldPattern
  { fieldPatternName :: !(Located Text), fieldPatternValue :: !(Maybe (Located Pattern)) }
data FieldInit = FieldInit
  { fieldInitName :: !(Located Text), fieldInitValue :: !(Maybe (Located Expression)) }
data MatchArm = MatchArm
  { armPattern :: !(Located Pattern), armGuard :: !(Maybe (Located Expression))
  , armBody :: !(Located Expression) }
data Literal
  = IntegerValue !Text | ResolvedInteger !IntegerKind !Integer
  | FloatValue !Text | DecimalValue !Text
  | StringValue !Text | CharValue !Char
  | BoolValue !Bool | NullValue
data Expression
  = LiteralExpression !Literal | NameExpression !(NonEmpty Text)
  | UnaryExpression !Text !(Located Expression)
  | BinaryExpression !(Located Expression) !Text !(Located Expression)
  | CallExpression !(Located Expression) ![Located Expression]
  | MemberExpression !(Located Expression) !(Located Text)
  | IndexExpression !(Located Expression) !(Located Expression)
  | TryExpression !(Located Expression) | AwaitExpression !(Located Expression)
  | TupleExpression ![Located Expression]
  | ArrayExpression ![Located Expression]
  | RecordExpression !ModuleName ![Located FieldInit]
  | BlockExpression !(Located Block)
  | IfExpression !(Located Expression) !(Located Block) !(Maybe (Located Expression))
  | IfLetExpression !(Located Pattern) !(Located Expression) !(Located Block)
      !(Maybe (Located Expression))
  | MatchExpression !(Located Expression) ![Located MatchArm]
  | WhileExpression !(Maybe (Located Text)) !(Located Expression) !(Located Block)
  | LoopExpression !(Maybe (Located Text)) !(Located Block)
  | ForExpression !(Located Pattern) !(Located Expression) !(Located Block)
  | ComptimeForExpression !ComptimeFor
  | InvalidExpression
```

data Attribute = Attribute
  { attributeName :: !(Located Text), attributeArguments :: ![Located Literal] }
data DeriveShape = RecordShape | SumShape
data Derive = Derive
  { deriveVisibility :: !Visibility, deriveTrait :: !(Located TypeSyntax)
  , deriveParameter :: !(Located Text), deriveShape :: !(Located DeriveShape)
  , deriveFunctions :: ![Located Function] }
data DeriveRequest = DeriveRequest
  { deriveRequestTrait :: !(Located TypeSyntax)
  , deriveRequestTarget :: !(Located TypeSyntax) }
data ComptimeFor = ComptimeFor
  { comptimeForElement :: !(Located Text), comptimeForType :: !(Located TypeSyntax)
  , comptimeForSource :: !(Located Expression)
  , comptimeForConstraints :: ![Located Constraint]
  , comptimeForBody :: !(Located Block) }

All constructors derive `Eq` and `Show` and are exported for parser construction and structural tests.

### Governance

- Every node has a stored form ([[Cache Persist]]), defined in [[Syntax Stored]]. A module's declarations and a function's body
  are stored as blocks of their own and read when first reached, so loading a stored module reads
  its name and imports and leaves the rest until something looks at it.

- `RangeExpression` holds two **optional** ends. A range is not a binary operator on two values,
  because either end may be absent and a binary node has no way to say so; an absent end means "as
  far as the thing this is applied to goes", which is what makes `items[2..]` the tail of a sequence
  the writer never measured.

- `ArrayPattern` holds the elements before the rest and the elements after it **apart**, rather than
  in one list with a marker inside. That is the shape the matcher needs — a prefix read from the
  front, a suffix from the back, and the rest between — and one list would mean finding the marker
  again at every use.

- `LetPatternStatement` carries the binding kind and an optional annotation, so `var {x, y} = point`
  binds parts that may be assigned and a reader can state the type of a value that never receives
  one name. It is a separate statement from `LetElseStatement` because the two ask opposite things
  of their pattern: with a fallback it must be able to fail, without one it must not.

- The short function literal builds `LambdaExpression` exactly as `fn(...)` does. **No node records
  which spelling was written**, so nothing after the parser can behave differently for one of them.

- `SetExpression` retains every written member in source order. It does not deduplicate in the
  frontend: duplicate expressions must still resolve, type-check, expand, and evaluate before the
  runtime Set collapses equal values.

- Data only: no parsing, desugaring, type logic, traversal framework, or evaluator behavior.
- Invalid nodes are explicit poison and never lower.
- Mutually recursive types remain co-located to avoid `hs-boot` cycles.
  `Attribute` is small but joins this file rather than standing alone: its
  argument literals live here, and splitting it out would trade one import
  cycle for a re-export. The file is past the 500-line default until the
  syntax partition lands; that split is tracked work, not drift.
- A declaration form with more than three components is a named record rather than a positional constructor, so adding a field to `Function`, `Trait`, or a type declaration cannot silently reorder existing arguments at a call site.
- An absent `functionBody` means a trait member declared without a default; it is the one legitimate bodiless function and is never produced at module scope.
- Patterns are syntax only: alternation is flat, a range keeps two literal endpoints, and a record rest is an explicit flag rather than an implied field list.
- `IfLetExpression` preserves the pattern condition the reader wrote so diagnostics and `:ast` do not expose an invented match. Its phases reuse ordinary pattern machinery; the tree adds surface identity, not new matching semantics.
- A foreign block retains its opaque handle names separately from its function declarations. A
  handle has no fields, constructors, or representation syntax in the tree.
- A foreign function retains an optional exact native symbol separately from its local value name.
  Name resolution and tooling use the local name; runtime installation alone reads the symbol.

### Linkage

- **Requires:** [[Syntax Located]], [[Syntax Name]], [[Pudu Program]], [[Pudu Type]].
- **Consumed by:** [[Syntax]], every parser module under [[src/Pudu/Frontend/Parser/_MOC]], and future name-resolution and typing phases.

## Algorithm

No algorithm; strict algebraic representation with derived equality/show for tests.

## Negative Logic (Prohibited Paths)

- No smart semantic defaults, hidden source global, or phase annotations.

## Edge Cases

- Empty block/module lists and explicit invalid nodes are representable for recovery; `InvalidDefinition` and `InvalidPattern` extend that poison discipline to type definitions and patterns.

## Depth

DEPTH 0.56 (MEDIUM). Breadth is inherent to the grammar; co-location is deliberate data recursion, not monolithic logic.

## Declared attributes

`Declaration` gains `AttributeDeclaration !AttributeDeclarationValue` as its last constructor, so stored interfaces keep the tags of the earlier constructors. `AttributeDeclarationValue` holds the visibility, the located name and the located parameter list; `AttributeParameter` is `TextParameter | IntegerParameter | NumberParameter | DecimalParameter | BoolParameter | CharParameter`.

## Grill Log

- **Q:** Give `IndexExpression` a list of indices? **A:** No; a separate `MultiIndexExpression` holds two or more, so every existing single-index path is untouched and the two operations stay distinct nodes (#534).

- **Q:** Why does the tree hold a `ResolvedInteger` the parser never builds? **A:** [[Compiler Literals]]
  writes it into the module the evaluator runs, once checking has fixed each literal's kind, so an
  evaluation reads a number instead of parsing text. Tooling reads the parser's tree, which never
  contains one.

- **Q:** Elaborate a Set literal into `setOf([..])` during parsing? **A:** No. _Rationale:_ that
  would fabricate source structure and spans, obscure the literal from formatting and tooling, and
  make empty-literal inference depend on a synthetic call. _Rejected:_ parser desugaring.

- **Q:** Split each recursive data type with `hs-boot`? **A:** No; keep the data knot in one behavior-free file. _Rationale:_ cycles add build complexity without modular behavior. _Rejected:_ artificial boot modules; all parser logic in the same file.

- **Q:** Why is a comptime element a typed binding rather than a `Pattern`? **A:** Unrolling needs one type per element, and a binding with its type ascribed states exactly that. _Rationale:_ a general pattern would need its own type language to say the same thing, and every design example binds one name with one type. _Rejected:_ a general pattern with destructuring, which the instantiator could not assign per-element types from.

- **Q:** Why do `derives` entries stay `TypeSyntax` rather than becoming paths? **A:** Resolution already walks type syntax, so entries resolve like every other written reference with no new representation. _Rationale:_ a parallel path type would need its own resolution, persistence, and tooling cases for the same names. _Rejected:_ a bespoke trait-path node.
- **Q:** Lower `if let` directly into `MatchExpression` while parsing? **A:** No; preserve a surface node. _Rationale:_ parser lowering makes source tools show syntax the reader did not write and lets synthetic-arm diagnostics leak. _Rejected:_ parser-only desugaring; a second pattern representation.
- **Q:** Store only the native symbol and derive the local name from it? **A:** No. _Rationale:_
  Raylib's `MemAlloc` is not a legal Pudu value name, and weakening one language's naming rules to
  imitate another loses local consistency. _Rejected:_ foreign symbols as local identifiers.

## Variants

- Later syntax families become separate files when they do not participate in this recursion knot.

## Resolved Grill Log for #876

- **Q:** What survives parsing? **A:** The foreign block retains located
  callbacks. A callback's context is an explicit member of its native
  parameter sequence. A foreign function parameter can mark a named
  context reference in sequence without manufacturing a type span.
- **Q:** What determines whether the fallback fits? **A:** The checker
  uses the unresolved located literal and the formed callback result type.

## Resolved Grill Log for #877 — Foreign extent relations

Retain located length units and target names on foreign parameters. A result can separately name the output slot containing its element count. Keep the nullable modifier's span for declaration diagnostics.

## Resolved Grill Log for Objective-C blocks

A callback parameter written `work: block Work` crosses as one pointer to a block literal, with passing mode BlockPassing and placement BlockCallback. The block is a stack block (isa `_NSConcreteStackBlock`, no copy or dispose helpers) whose last field is the registration key, and it lives for the foreign call only. A callee that keeps the block copies it with `Block_copy`; the copy carries the key, which is how escaping blocks are copied. The block's invoke receives the block first, so the callback must declare its context first; the checker refuses otherwise with E3063 ("callback X must take its context first to cross as a block"). A late invocation after unregister finds the key retired and answers the fallback.

## Resolved Grill Log for #1455

- **Q:** Where is a shape bound recognised? **A:** Here, by `isShapeBound` for one bound and `shapeBounded` for a parameter list. The printer, the expander and the documentation index ask the same question.

## Referenced by

[[src/Pudu/Frontend/Syntax/_MOC]] · [[Syntax]] · [[Parser Expression]] · [[Parser Import]] · [[Parser Binding]] · [[Frontend]]

### Split callback placement Grill Log resolved

Callback placement distinguishes a projected trampoline from a typed registration context.

## Resolved Grill Log for callback byte runs

Carry the written extent beside the callback parameter.

## Resolved Grill Log for callback groups

A callback group keeps its located name and written field order. It contributes one token name and one constructor to the foreign block.

## Resolved Grill Log for Objective-C declarations

Class declarations also name opaque foreign types. Use an explicit method marker to distinguish a class receiver from a source instance receiver.

## Resolved Grill Log for Objective-C delegates

A delegate declaration is one node holding the class symbol, the handle name, the callback group name, and its entries as ForeignDelegateMethod pairs of member name and selector. `foreignValueNames` publishes the delegate name as a value, so the constructor call resolves through the path ordinary foreign values use.
