{-| @Program.Syntax.Tree — models recoverable surface structure -}
module Pudu.Frontend.Syntax.Tree
  ( ArrayRest (..)
  , Attribute (..)
  , AttributeDeclarationValue (..)
  , AttributeParameter (..)
  , attributeSignature
  , BindingKind (..)
  , Block (..)
  , Capability (..)
  , ComptimeFor (..)
  , Constraint (..)
  , Declaration (..)
  , Derive (..)
  , DeriveRequest (..)
  , DeriveShape (..)
  , Expression (..)
  , FieldDeclaration (..)
  , FieldInit (..)
  , FieldPattern (..)
  , Function (..)
  , lambdaName
  , requiredParameterCount
  , FunctionBody (..)
  , Foreign (..)
  , foreignCallbackNames
  , foreignValueNames
  , isShapeBound
  , shapeBounded
  , ForeignCallback (..)
  , ForeignCallbackGroup (..)
  , ForeignDelegate (..)
  , ForeignDelegateMethod (..)
  , ForeignCallbackMember (..)
  , ForeignCallbackParameter (..)
  , ForeignFunction (..)
  , ForeignClass (..)
  , ForeignMethod (..)
  , ForeignLength (..)
  , ForeignParameter (..)
  , ForeignCallbackPassing (..)
  , Impl (..)
  , Import (..)
  , Literal (..)
  , Macro (..)
  , MacroKind (..)
  , MacroParam (..)
  , MatchArm (..)
  , Module (..)
  , Parameter (..)
  , Pattern (..)
  , Statement (..)
  , Template (..)
  , TemplateBody (..)
  , TemplateFieldFilter (..)
  , TemplateKeyTarget (..)
  , TemplateMatchArm (..)
  , TemplateParam (..)
  , TemplatePattern (..)
  , TemplateTypeExpr (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  , Visibility (..)
  ) where

import Data.List.NonEmpty (NonEmpty)
import GHC.Generics (Generic)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Foreign.Extent (ExtentUnit)
import Pudu.Frontend.Syntax.Located (Located, locatedValue)
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.IntegerLiteral (IntegerKind)
import Pudu.Source (Span)

{-| @Program.Syntax.Module — groups imports and declarations -}
data Module = Module
  { moduleSpan :: !Span
  , moduleName :: !(Located ModuleName)
  , moduleImports :: ![Located Import]
  , moduleDeclarations :: ![Located Declaration]
  {-| Attributes written before `module`. -}
  , moduleAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

{-| @Module.Syntax.Import — records one explicit dependency -}
data Import = Import
  { importModule :: !(Located ModuleName)
  , importAlias :: !(Maybe (Located Text))
  , importItems :: ![Located Text]
  }
  deriving stock (Eq, Show, Generic)

{-| @Module.Syntax.Visibility — marks explicit public declarations -}
data Visibility = Private | Exported
  deriving stock (Eq, Ord, Show, Generic)

{-| @Program.Syntax.Capability — one unchecked ability an unsafe context grants.

    The set is the one [[grammar/pudu]]'s unsafe boundary enumerates, so naming
    a capability says exactly which invariant the reader is taking on rather
    than switching every check off at once. -}
data Capability
  = RawCapability
  | ForeignCapability
  | UncheckedCapability
  | NullCapability
  deriving stock (Eq, Ord, Show, Enum, Bounded, Generic)

{-| @Program.Syntax.BindingKind — distinguishes binding lifetime policy -}
data BindingKind = Immutable | Mutable | CompileTime
  deriving stock (Eq, Ord, Show, Generic)

{-| @Program.Syntax.Declaration — models admitted declaration forms -}
data Declaration
  = BindingDeclaration
      !Visibility
      !BindingKind
      !(Located Text)
      !(Maybe (Located TypeSyntax))
      !(Located Expression)
      ![Located Attribute]
  | FunctionDeclaration !Function
  | TypeDeclaration !TypeDeclarationValue
  | TraitDeclaration !Trait
  | ImplDeclaration !Impl
  | MacroDeclaration !Macro
  {-| A derive definition or a standalone derive request. Both stay in the
      tree exactly as written: checking happens once at the definition and
      instantiation produces ordinary impls later, so neither phase may see
      the other one's node in place of these. -}
  | DeriveDeclaration !Derive
  | DeriveImplDeclaration !DeriveRequest
  {-| A library written elsewhere, and the functions this program calls in it.

      Declared in a block because the library is what they share: it is opened
      once, its version is one fact, and what a program reaches outside itself
      is one place to look. -}
  | ForeignDeclaration !Foreign
  | InvalidDeclaration
  {-| An attribute a module gives meaning to. Last, so stored interfaces keep
      the tags of every earlier form. -}
  | AttributeDeclaration !AttributeDeclarationValue
  {-| A compile-time type template declaration (`template Name[params] { ... }`).
      Expanded into ordinary record, sum, or alias declarations before resolution. -}
  | TemplateDeclaration !Template
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.AttributeDeclaration — the name `@name` writes and the
    literal kind of each argument it takes. -}
data AttributeDeclarationValue = AttributeDeclarationValue
  { attributeDeclarationVisibility :: !Visibility
  , attributeDeclarationName :: !(Located Text)
  , attributeDeclarationParameters :: ![Located AttributeParameter]
  }
  deriving stock (Eq, Show, Generic)

{-| The literal kinds an attribute argument may take. A number accepts an
    integer literal too, since `@min(0)` and `@min(0.5)` mean the same kind. -}
data AttributeParameter
  = TextParameter
  | IntegerParameter
  | NumberParameter
  | DecimalParameter
  | BoolParameter
  | CharParameter
  {-| A literal the annotated field takes. -}
  | FieldParameter
  deriving stock (Eq, Ord, Show, Generic)

{-| The declaration as written: `attribute @name` or `attribute @name(Str, Float)`. -}
attributeSignature :: AttributeDeclarationValue -> Text
attributeSignature value = "attribute @" <> locatedValue (attributeDeclarationName value) <> arguments
 where
  arguments = case map (parameterName . locatedValue) (attributeDeclarationParameters value) of
    [] -> ""
    names -> "(" <> Text.intercalate ", " names <> ")"
  parameterName parameter = case parameter of
    TextParameter -> "Str"
    IntegerParameter -> "Int"
    NumberParameter -> "Float"
    DecimalParameter -> "Decimal"
    BoolParameter -> "Bool"
    CharParameter -> "Char"
    FieldParameter -> "Field"

{-| @Program.Syntax.Function — carries one complete function signature. The body
    is absent only for a trait member that declares behavior without providing
    a default implementation. -}
data Function = Function
  { functionVisibility :: !Visibility
  , functionAsync :: !Bool
  , functionUnsafe :: !(Maybe [Located Capability])
  , functionComptime :: !Bool
  , functionName :: !(Located Text)
  , functionTypeParams :: ![Located TypeParam]
  , functionParameters :: ![Located Parameter]
  , functionReturn :: !(Maybe (Located TypeSyntax))
  , functionConstraints :: ![Located Constraint]
  , functionBody :: !(Maybe (Located FunctionBody))
  , functionAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

{-| How many arguments a call of this function must supply.

    Its parameters, less the trailing ones that have defaults. Only a trailing
    run may be omitted: a default written before a parameter that has none
    cannot be skipped, because the next argument would take its place. -}
requiredParameterCount :: Function -> Int
requiredParameterCount value =
  length (dropWhile defaulted (reverse (functionParameters value)))
 where
  defaulted parameter = parameterDefault (locatedValue parameter) /= Nothing

{-| @Type.Syntax.TypeParam — one declared generic parameter and its bounds -}
data TypeParam = TypeParam
  { typeParamName :: !(Located Text)
  {-| How many type arguments the parameter takes.

      Zero is the ordinary parameter, standing for a type. A parameter written
      `F[_]` stands for a constructor of one argument, and may be applied to
      exactly that many. The arity is written rather than read from how the
      parameter is used, so the declaration says what the parameter is and a
      wrong application is reported where it is written. -}
  , typeParamArity :: !Int
  , typeParamBounds :: ![Located TypeSyntax]
  }
  deriving stock (Eq, Show, Generic)

{-| Whether a parameter is bounded by a shape, `T extends { name: Str }`.
    Expansion replaces each use of such a declaration with a copy for the types
    it names. -}
shapeBounded :: [Located TypeParam] -> Bool
shapeBounded = any (any isShapeBound . typeParamBounds . locatedValue)

isShapeBound :: Located TypeSyntax -> Bool
isShapeBound bound = case locatedValue bound of
  TemplateType (ExtendsBoundExpr _) -> True
  _ -> False

{-| @Type.Syntax.Constraint — one `where` obligation -}
data Constraint = Constraint
  { constraintSubject :: !(Located Text)
  , constraintBounds :: ![Located TypeSyntax]
  }
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.Declaration — names a record, sum, or alias definition -}
data TypeDeclarationValue = TypeDeclarationValue
  { typeVisibility :: !Visibility
  , typeAttributes :: ![Located Attribute]
  , typeName :: !(Located Text)
  , typeTypeParams :: ![Located TypeParam]
  , typeDefinition :: !(Located TypeDefinition)
  {-| The derives clause, in written order. Shape checking belongs to a later
      phase; the tree keeps what was named so a duplicate names the same entry
      the parser already kept. -}
  , typeDerives :: ![Located TypeSyntax]
  }
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.Definition — distinguishes the three declared shapes -}
data TypeDefinition
  = RecordDefinition ![Located FieldDeclaration]
  | SumDefinition ![Located Variant]
  | AliasDefinition !(Located TypeSyntax)
  | InvalidDefinition
  {-| `type User extends Entity = { ... }`, flattened into `RecordDefinition`
      by template expansion before name resolution. -}
  | ExtendedRecordDefinition !(Located TypeSyntax) ![Located FieldDeclaration]
  | RefinedDefinition !(Located TypeSyntax) !(Located Expression)
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.Field — one record field and its declared mutability -}
data FieldDeclaration = FieldDeclaration
  { fieldMutable :: !Bool
  , fieldAttributes :: ![Located Attribute]
  , fieldName :: !(Located Text)
  , fieldType :: !(Located TypeSyntax)
  }
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.Variant — one sum variant and its payload shape -}
data Variant = Variant
  { variantAttributes :: ![Located Attribute]
  , variantName :: !(Located Text)
  , variantPayload :: !VariantPayload
  }
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.VariantPayload — unit, positional, or record payload -}
data VariantPayload
  = UnitPayload
  | TuplePayload ![Located TypeSyntax]
  | RecordPayload ![Located FieldDeclaration]
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Trait — declares a behavior contract without state -}
data Trait = Trait
  { traitVisibility :: !Visibility
  , traitName :: !(Located Text)
  , traitTypeParams :: ![Located TypeParam]
  , traitConstraints :: ![Located Constraint]
  , traitMembers :: ![Located Function]
  , traitAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Impl — implements one trait for one nominal type -}
data Impl = Impl
  { implTypeParams :: ![Located TypeParam]
  , implTrait :: !(Located TypeSyntax)
  , implTarget :: !(Located TypeSyntax)
  , implConstraints :: ![Located Constraint]
  , implFunctions :: ![Located Function]
  , implAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Macro — a typed syntax transformer.

    Each parameter declares the kind of syntax it accepts, which is what lets a
    mismatch be reported against the call rather than against a matcher, and
    what lets the expander know which identifiers the body introduced. -}
data Macro = Macro
  { macroVisibility :: !Visibility
  , macroName :: !(Located Text)
  , macroParameters :: ![Located MacroParam]
  , macroBody :: !(Located Expression)
  , macroAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

data MacroParam = MacroParam
  { macroParamName :: !(Located Text)
  , macroParamKind :: !MacroKind
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.MacroKind — the syntax a macro parameter accepts -}
data MacroKind
  = ExpressionKind
  | IdentifierKind
  | BlockKind
  deriving stock (Eq, Ord, Show, Enum, Bounded, Generic)

{-| The name a function literal is known by.

    Every closure carries a name for diagnostics and for `renderValue`, and a
    literal has none the reader wrote. This spelling cannot collide with a
    declared name, because an identifier cannot contain a space. -}
lambdaName :: Text
lambdaName = "<fn>"

{-| @Program.Syntax.Parameter — preserves function input syntax -}
data Parameter = Parameter
  { parameterName :: !(Located Text)
  , parameterType :: !(Maybe (Located TypeSyntax))
  , parameterDefault :: !(Maybe (Located Expression))
  }
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.Reference — models unresolved type spelling -}
data TypeSyntax
  = NamedType !ModuleName ![Located TypeSyntax]
  | DynamicType !ModuleName
  | ReferenceType !Bool !(Located TypeSyntax)
  | TupleType ![Located TypeSyntax]
  | FunctionType !Bool ![Located TypeSyntax] !(Located TypeSyntax)
  {-| A function that requires unchecked abilities of whoever calls it.

      Written as a prefix on the type rather than as part of the function
      arrow, so an ordinary signature stays exactly what it was and only the
      declarations that require something say so. -}
  | UnsafeType ![Located Capability] !(Located TypeSyntax)
  | UnitType
  | InvalidType
  {-| Compile-time type algebra (`{ ... }`, `only`, `without`, `extends ? :`,
      `infer`, `{ for K in keyof T => ... }`, variadic `fn(.._) -> ...`),
      expanded into ordinary `TypeSyntax` before resolution. -}
  | TemplateType !TemplateTypeExpr
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Template — pure compile-time type transformer declaration -}
data Template = Template
  { templateVisibility :: !Visibility
  , templateName :: !(Located Text)
  , templateParams :: ![Located TemplateParam]
  , templateBody :: !(Located TemplateBody)
  , templateAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

data TemplateParam = TemplateParam
  { templateParamName :: !(Located Text)
  , templateParamExtends :: !(Maybe (Located TypeSyntax))
  , templateParamDefault :: !(Maybe (Located TypeSyntax))
  }
  deriving stock (Eq, Show, Generic)

data TemplateBody
  = TemplateTypeBody !(Located TypeSyntax)
  | TemplateMatchBody !(Located TypeSyntax) ![Located TemplateMatchArm]
  deriving stock (Eq, Show, Generic)

data TemplateMatchArm = TemplateMatchArm
  { templateArmPattern :: !(Located TemplatePattern)
  , templateArmBody :: !(Located TypeSyntax)
  }
  deriving stock (Eq, Show, Generic)

data TemplatePattern
  = TemplateRecordPat !(Located Text)
  | TemplateSumPat !(Located Text)
  | TemplateOptionPat !(Located Text)
  | TemplateArrayPat !(Located Text)
  | TemplateFnPat !(Located Text) !(Located Text)
  | TemplateAsyncFnPat !(Located Text) !(Located Text)
  | TemplateWildPat !(Located Text)
  deriving stock (Eq, Show, Generic)

data TemplateFieldFilter
  = FilterExtends !Bool !(Located TypeSyntax) !(Located TypeSyntax)
  | FilterMutable !Bool !(Located Text)
  deriving stock (Eq, Show, Generic)

data TemplateKeyTarget
  = KeyParamTarget !(Located Text)
  | KeyListTarget ![Located Text]
  deriving stock (Eq, Show, Generic)

{-| @Type.Syntax.TemplateExpr — compile-time type algebra expressions -}
data TemplateTypeExpr
  = RecordShapeExpr ![Located FieldDeclaration]
  | ConditionalTypeExpr !(Located TypeSyntax) !(Located TypeSyntax) !(Located TypeSyntax) !(Located TypeSyntax)
  | InferTypeExpr !(Located Text) !(Maybe (Located TypeSyntax))
  | WithoutTypeExpr !(Located TypeSyntax) !TemplateKeyTarget
  | OnlyTypeExpr !(Located TypeSyntax) !TemplateKeyTarget
  | KeySetTypeExpr ![Located Text]
  | MapFieldsTypeExpr !(Located Text) !(Located TypeSyntax) !(Maybe TemplateFieldFilter) !(Located TypeSyntax)
  | FieldLookupTypeExpr !(Located TypeSyntax) !(Located Text)
  | VariadicFnTypeExpr !Bool !(Maybe (Located Text)) !(Located TypeSyntax)
  | ExtendsBoundExpr !(Located TypeSyntax)
  | TypeOfExpr !(Located Text)
  | MergeTypeExpr !(Located TypeSyntax) !(Located TypeSyntax)
  | StringLiteralTypeExpr !Text
  | SpreadTypeExpr !(Located TypeSyntax)
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.FunctionBody — distinguishes block and expression bodies -}
data FunctionBody
  = BlockBody !(Located Block)
  | ExpressionBody !(Located Expression)
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Block — orders statements and optional result -}
data Block = Block
  { blockStatements :: ![Located Statement]
  , blockResult :: !(Maybe (Located Expression))
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Statement — models non-result block entries -}
data Statement
  = DeclarationStatement !(Located Declaration)
  | ExpressionStatement !(Located Expression)
  | ReturnStatement !(Maybe (Located Expression))
  | BreakStatement !(Maybe (Located Text)) !(Maybe (Located Expression))
  | ContinueStatement !(Maybe (Located Text))
  {-| `let PATTERN = EXPRESSION else BLOCK`. The pattern binds for the rest of
      the enclosing block, which the fallback pays for by not being able to
      reach it. -}
  | LetElseStatement !(Located Pattern) !(Located Expression) !(Located Block)
  {-| `let PATTERN = EXPRESSION`, where the pattern takes a value apart rather
      than naming it whole: `let {x, y} = point`, `let (a, b) = pair`,
      `let [head, ..rest] = items`.

      It carries the binding kind so `var {x, y} = point` binds parts that may
      be assigned, and an optional annotation for the subject as a whole, which
      is the only place a reader can state the type of a value that is never
      given one name. A pattern here may only fail on a sequence's length; one
      that tests a tag or a literal needs `let ... else`, which has somewhere
      to go when the test fails. -}
  | LetPatternStatement
      !BindingKind
      !(Located Pattern)
      !(Maybe (Located TypeSyntax))
      !(Located Expression)
  | InvalidStatement
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Literal — preserves unresolved literal values

    `ResolvedInteger` is never parsed: [[Compiler Literals]] writes it into the
    module the evaluator runs, once checking has fixed the literal's kind. -}
data Literal
  = IntegerValue !Text
  | ResolvedInteger !IntegerKind !Integer
  | FloatValue !Text
  | DecimalValue !Text
  | StringValue !Text
  | CharValue !Char
  | BoolValue !Bool
  | NullValue
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Pattern — models match and binding-position patterns -}
data Pattern
  = WildcardPattern
  | BindingPattern !(Located Text)
  | LiteralPattern !Literal
  | RangePattern !Literal !Bool !Literal
  | TuplePattern ![Located Pattern]
  {-| A sequence taken apart by position: `[first, second]`, or
      `[first, ..rest]` where the rest is everything the named elements did not
      take.

      The elements before the rest and the elements after it are held apart
      rather than in one list with a marker inside it, because that is the
      shape the matcher needs: a prefix is read from the front, a suffix from
      the back, and what lies between them is the rest. Holding them in one
      list would mean finding the marker again at every use. -}
  | ArrayPattern ![Located Pattern] !(Maybe ArrayRest) ![Located Pattern]
  | ConstructorPattern !ModuleName ![Located Pattern]
  | RecordPattern !(Maybe ModuleName) ![Located FieldPattern] !Bool
  | AlternativePattern ![Located Pattern]
  | InvalidPattern
  deriving stock (Eq, Show, Generic)

{-| The `..` in a sequence pattern, and the name it binds when it binds one.

    `..` skips what it covers and `..rest` holds it, so a program that only
    needs the front of a sequence does not have to name what follows. -}
data ArrayRest
  = IgnoredRest !Span
  | BoundRest !(Located Text)
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.FieldPattern — one record field pattern; an absent value
    binds the field to its own name. -}
data FieldPattern = FieldPattern
  { fieldPatternName :: !(Located Text)
  , fieldPatternValue :: !(Maybe (Located Pattern))
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.FieldInit — one field of a record construction; an absent
    value takes the binding with the field's own name. -}
{-| A library written elsewhere. -}
data Foreign = Foreign
  { foreignVisibility :: !Visibility
  , foreignLibrary :: !(Located Text)
  {-| The version the declaration expects, where it names one. Recorded rather
      than enforced: nothing here fetches or verifies a library, and claiming
      to check a version this cannot see would be worse than saying nothing. -}
  , foreignVersion :: !(Maybe (Located Text))
  {-| The opaque things this library hands back, named so a signature can say
      which one it means. A library's handles are not interchangeable — a window
      is not a texture — and one address type for all of them makes passing the
      wrong one a fault the library reports rather than one the checker does. -}
  , foreignTypes :: ![Located Text]
  , foreignClasses :: ![ForeignClass]
  , foreignCallbacks :: ![Located ForeignCallback]
  , foreignCallbackGroups :: ![Located ForeignCallbackGroup]
  , foreignDelegates :: ![Located ForeignDelegate]
  , foreignFunctions :: ![Located ForeignFunction]
  , foreignAttributes :: ![Located Attribute]
  }
  deriving stock (Eq, Show, Generic)

{-| An Objective-C class this program defines at run time. Each method is a
    member of one callback group, and an instance carries that group's
    registration, so a framework holding the object calls the handlers. -}
data ForeignDelegate = ForeignDelegate
  { foreignDelegateName :: !(Located Text)
  , foreignDelegateSymbol :: !(Located Text)
  , foreignDelegateGroup :: !(Located Text)
  , foreignDelegateMethods :: ![ForeignDelegateMethod]
  }
  deriving stock (Eq, Show, Generic)

data ForeignDelegateMethod = ForeignDelegateMethod
  { foreignDelegateMember :: !(Located Text)
  , foreignDelegateSelector :: !(Located Text)
  }
  deriving stock (Eq, Show, Generic)

{-| The names a block binds as values: callback and group constructors, and
    delegate constructors. Delegates are also handle types. -}
foreignValueNames :: Foreign -> [Located Text]
foreignValueNames declared =
  foreignCallbackNames declared <> map (foreignDelegateName . locatedValue) (foreignDelegates declared)

foreignCallbackNames :: Foreign -> [Located Text]
foreignCallbackNames declared =
  map (foreignCallbackName . locatedValue) (foreignCallbacks declared)
    <> map (foreignCallbackGroupName . locatedValue) (foreignCallbackGroups declared)

data ForeignCallbackGroup = ForeignCallbackGroup
  { foreignCallbackGroupName :: !(Located Text)
  , foreignCallbackGroupMembers :: ![ForeignCallbackMember]
  }
  deriving stock (Eq, Show, Generic)

data ForeignCallbackMember = ForeignCallbackMember
  { foreignCallbackMemberName :: !(Located Text)
  , foreignCallbackMemberType :: !(Located Text)
  }
  deriving stock (Eq, Show, Generic)

{-| The callback signature keeps the native argument order, including the
    context word that has no corresponding Pudu argument. -}
data ForeignCallback = ForeignCallback
  { foreignCallbackName :: !(Located Text)
  , foreignCallbackParameters :: ![Located ForeignCallbackParameter]
  , foreignCallbackResult :: !(Located TypeSyntax)
  , foreignCallbackFallback :: !(Maybe (Located Literal))
  }
  deriving stock (Eq, Show, Generic)

data ForeignCallbackParameter
  = ForeignCallbackContext
  | ForeignCallbackArgument !(Located Text) !Bool !(Located TypeSyntax) !(Maybe ForeignLength)
  deriving stock (Eq, Show, Generic)

{-| One function in a foreign library, as this program asserts its shape.

    The assertion is unverifiable — a wrong width is a corrupted stack rather
    than a diagnostic — which is why reaching one needs `unsafe`. -}
data ForeignClass = ForeignClass
  { foreignClassName :: !(Located Text)
  , foreignClassSymbol :: !(Located Text)
  }
  deriving stock (Eq, Show, Generic)

data ForeignMethod = ForeignMethod
  { foreignMethodSelector :: !(Located Text)
  , foreignMethodClass :: !(Maybe (Located Text))
  }
  deriving stock (Eq, Show, Generic)

data ForeignFunction = ForeignFunction
  { foreignName :: !(Located Text)
  {-| The exact symbol the library exports when it differs from the local
      value name. Tooling and calls keep the local name; only lookup reads this. -}
  , foreignSymbol :: !(Maybe (Located Text))
  , foreignMethod :: !(Maybe ForeignMethod)
  , foreignParameters :: ![Located ForeignParameter]
  , foreignResult :: !(Located TypeSyntax)
  , foreignResultLength :: !(Maybe (Located Text))
  {-| Written `borrowed`: the library keeps what it returns, so nothing here
      releases it and no release may be named for it. -}
  , foreignResultBorrowed :: !Bool
  {-| Written `counted`: the result is another reference to something the
      library counts, and owes its own release even where an existing reference
      is the same address. -}
  , foreignResultCounted :: !Bool
  {-| The function that releases what this one returns, when what it returns
      must be released. -}
  , foreignReleasedBy :: !(Maybe (Located Text))
  }
  deriving stock (Eq, Show, Generic)

{-| One parameter of a foreign function.

    An ordinary parameter is a value the caller sends. An output slot is storage
    the boundary supplies and the library writes into: the caller sends nothing
    for it, and what the library left there comes back beside the result. Most C
    libraries hand back the resource they made this way, which is why the
    distinction is in the declaration rather than in a comment. -}
{-| How a callback token reaches native code: as a static trampoline, as
    the registration context paired with a trampoline elsewhere, or as an
    Objective-C block whose invoke is the trampoline. -}
data ForeignCallbackPassing = TrampolinePassing | ContextPassing | BlockPassing
  deriving stock (Eq, Show, Generic)

data ForeignParameter = ForeignParameter
  { foreignParameterName :: !(Located Text)
  {-| A native context slot refers to a callback argument by name and has no
      separately written type. -}
  , foreignParameterContext :: !Bool
  , foreignParameterCallbackPassing :: !(Maybe ForeignCallbackPassing)
  , foreignParameterType :: !(Maybe (Located TypeSyntax))
  {-| Whether the library writes this parameter rather than reading it. -}
  , foreignParameterOut :: !Bool
  {-| What releases the handle an owned slot received, and whether the slot was
      written `owned` at all — a handle slot that is not owned is refused, so
      the two are recorded separately. -}
  , foreignParameterOwned :: !Bool
  , foreignParameterNullable :: !(Maybe Span)
  , foreignParameterLength :: !(Maybe ForeignLength)
  , foreignParameterReleasedBy :: !(Maybe (Located Text))
  }
  deriving stock (Eq, Show, Generic)

{-| A length's written unit and the ordered buffer names it bounds. -}
data ForeignLength = ForeignLength !(Located ExtentUnit) !(NonEmpty (Located Text))
  deriving stock (Eq, Show, Generic)

data FieldInit = FieldInit
  { fieldInitName :: !(Located Text)
  , fieldInitValue :: !(Maybe (Located Expression))
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.MatchArm — one `case` pattern, optional guard, and body -}
data MatchArm = MatchArm
  { armPattern :: !(Located Pattern)
  , armGuard :: !(Maybe (Located Expression))
  , armBody :: !(Located Expression)
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Expression — models admitted expression forms -}
data Expression
  = LiteralExpression !Literal
  | NameExpression !(NonEmpty Text)
  | UnaryExpression !Text !(Located Expression)
  | BinaryExpression !(Located Expression) !Text !(Located Expression)
  | CallExpression !(Located Expression) ![Located Expression]
  | MemberExpression !(Located Expression) !(Located Text)
  | IndexExpression !(Located Expression) !(Located Expression)
  {-| `a[i, j, ...]`: one indexing operation with two or more indices, as
      opposed to `a[i][j]`, which indexes twice. The list always holds at
      least two indices; one index is an `IndexExpression`. -}
  | MultiIndexExpression !(Located Expression) ![Located Expression]
  {-| `a..b`, `a..=b`, `a..`, `..b`, `..`.

      A range is its own node rather than a binary operator on two numbers,
      because either end may be absent and a binary node has no way to say so.
      An absent end means "as far as the thing being indexed goes", which is
      what makes `items[2..]` the tail of a sequence without the writer having
      to ask how long it is. -}
  | RangeExpression !(Maybe (Located Expression)) !Bool !(Maybe (Located Expression))
  | TryExpression !(Located Expression)
  | AwaitExpression !(Located Expression)
  | TupleExpression ![Located Expression]
  | ArrayExpression ![Located Expression]
  | SetExpression ![Located Expression]
  | UnsafeExpression ![Located Capability] !(Located Block)
  | MacroCall !(Located Text) ![Located Expression]
  | ScopeExpression !(Located Block)
  | LambdaExpression !Function
  | TypeApplication !(Located Expression) ![Located TypeSyntax]
  | RecordExpression !ModuleName ![Located FieldInit]
  {-| A record that is another record with some fields different.

      The language has no other way to say it, and without one, changing a
      single field of a ten-field record means writing the other nine out —
      which is not merely tedious: the nine that were copied are nine chances
      to copy one wrong, and a reader cannot see which field the expression is
      actually about. -}
  | RecordUpdateExpression !ModuleName !(Located Expression) ![Located FieldInit]
  | BlockExpression !(Located Block)
  | IfExpression !(Located Expression) !(Located Block) !(Maybe (Located Expression))
  | IfLetExpression !(Located Pattern) !(Located Expression) !(Located Block)
      !(Maybe (Located Expression))
  | MatchExpression !(Located Expression) ![Located MatchArm]
  | WhileExpression !(Maybe (Located Text)) !(Located Expression) !(Located Block)
  {-| `while let PATTERN = EXPRESSION BLOCK`. The subject is read again before
      each turn and the loop ends the first time the pattern does not match. -}
  | WhileLetExpression
      !(Maybe (Located Text))
      !(Located Pattern)
      !(Located Expression)
      !(Located Block)
  | LoopExpression !(Maybe (Located Text)) !(Located Block)
  | ForExpression !(Maybe (Located Text)) !(Located Pattern) !(Located Expression) !(Located Block)
  {-| `comptime for element: Type in list where Bounds { body }`. The element
      is a binding with its type written down, rather than a general pattern:
      unrolling needs one type per element, and a binding with an ascribed
      type is exactly what states it. General destructuring stays a later
      design; the tree keeps the typed binding so no phase invents one. -}
  | ComptimeForExpression !ComptimeFor
  | InvalidExpression
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.Attribute — inert compile-time metadata on a declaration.

    An attribute is a name with literal arguments only: unsigned integers,
    decimals, strings, chars, `true`, `false`, and `null`. Anything else would
    need evaluation to stay inert, and a leading `-` parses as negation
    rather than as part of the number. Attributes are read by compile-time
    code alone; the tree carries them so later phases never re-lex them. -}
data Attribute = Attribute
  { attributeName :: !(Located Text)
  , attributeArguments :: ![Located Literal]
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.DeriveShape — the kind of type a derive accepts. -}
data DeriveShape = RecordShape | SumShape
  deriving stock (Eq, Ord, Show, Enum, Bounded, Generic)

{-| @Program.Syntax.Derive — a trait's implementation strategy for one shape.

    Members are ordinary functions checked once at the definition; a use site
    only proves bounds. The trait and target stay type syntax so resolution
    treats them like every other written reference. -}
data Derive = Derive
  { deriveVisibility :: !Visibility
  , deriveTrait :: !(Located TypeSyntax)
  , deriveParameter :: !(Located Text)
  , deriveShape :: !(Located DeriveShape)
  , deriveFunctions :: ![Located Function]
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.DeriveRequest — `derive impl X for T` written apart from
    the type, under the existing orphan rules. -}
data DeriveRequest = DeriveRequest
  { deriveRequestTrait :: !(Located TypeSyntax)
  , deriveRequestTarget :: !(Located TypeSyntax)
  }
  deriving stock (Eq, Show, Generic)

{-| @Program.Syntax.ComptimeFor — one compile-time unrolled loop.

    The source list is known while compiling and each element may have its
    own type, which is why the construct unrolls rather than looping. The
    `where` bounds state what every element's types must satisfy; they reuse
    the ordinary constraint node so generic checking needs no second shape. -}
data ComptimeFor = ComptimeFor
  { comptimeForElement :: !(Located Text)
  , comptimeForType :: !(Located TypeSyntax)
  , comptimeForSource :: !(Located Expression)
  , comptimeForConstraints :: ![Located Constraint]
  , comptimeForBody :: !(Located Block)
  }
  deriving stock (Eq, Show, Generic)
