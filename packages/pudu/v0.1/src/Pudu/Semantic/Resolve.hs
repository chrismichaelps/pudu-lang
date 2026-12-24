{-| @Semantic.Resolve.Module — resolves names to symbols -}
module Pudu.Semantic.Resolve
  ( Resolution (..)
  , resolveModule
  , resolveModuleRebinding
  , resolveModuleWith
  ) where

import Control.Monad (when)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Text (Text)
import Pudu.Diagnostic (Diagnostic, sortDiagnostics)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , ComptimeFor (..)
  , Constraint (..)
  , Declaration (..)
  , Derive (..)
  , DeriveRequest (..)
  , Expression (..)
  , FieldDeclaration (..)
  , FieldInit (..)
  , Foreign (..)
  , ForeignCallback (..)
  , ForeignCallbackGroup (..)
  , ForeignCallbackMember (..)
  , ForeignCallbackPassing (..)
  , ForeignCallbackParameter (..)
  , ForeignFunction (..)
  , ForeignParameter (..)
  , Function (..)
  , FunctionBody (..)
  , Impl (..)
  , Import (..)
  , MatchArm (..)
  , Module (..)
  , Parameter (..)
  , Statement (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  , BindingKind (Mutable)
  , Visibility (Private)
  , foreignCallbackNames
  , foreignValueNames
  )
import Pudu.Semantic.Prelude
  ( isPreludeModule
  , preludeTypeNames
  , preludeValueNames
  , wiredInTypeNames
  )
import Pudu.Semantic.Interface
  ( ExportIndex
  , ImportBinding (..)
  , importBindings
  , isolatedImportBindings
  )
import Pudu.Semantic.Resolve.Context
  ( Resolver
  , ResolverProducts (..)
  , declareBuiltin
  , declarePreludeName
  , declareNamed
  , declareModuleQualifier
  , inScope
  , inScopeOver
  , insideLoop
  , outsideLoops
  , recordVariantSymbol
  , visibleAfter
  , bindsAgain
  , replacingFrom
  , resolveLoopTarget
  , resolveTypeName
  , resolveExpressionName
  , setReflectionImports
  , declareLoopTypeParameter
  , declareReflectedTypeParameter
  , inDeriveDefinition
  , withDeriveDefinition
  , withCanonicalTypes
  , runResolver
  )
import Pudu.Semantic.Resolve.Bindings (bindPattern, bindPatternWith)
import Pudu.Semantic.Resolve.Ambiguity (PathUse (ValuePath), recordImportedVariants, rejectImportedPath)
import Pudu.Semantic.Resolve.Canonical (resolveHead, resolveMemberHead, resolveConstructorPath, resolveTypePath)
import Pudu.Semantic.ScopeIndex (ScopeIndex, delimitedExtent, spanExtent, spanningExtent)
import Pudu.Semantic.Symbol (Namespace (..), Reference, Symbol (..), SymbolOrigin (..))
import Pudu.Source (Span, spanEnd, spanOrigin, unOffset, spanStart)

{-| @Semantic.Resolve.Result — the symbol table and reference map later phases
    consume, separate from the diagnostics produced alongside them -}
data Resolution = Resolution
  { resolutionSymbols :: ![Symbol]
  , resolutionReferences :: ![Reference]
  , resolutionExports :: ![Symbol]
  , resolutionScopes :: !ScopeIndex
  }
  deriving stock (Eq, Show)

{-| Resolve one parsed module. The walk is two-pass at module scope so a
    declaration may reference one that appears later in the file. -}
resolveModule :: Module -> (Resolution, [Diagnostic])
resolveModule = resolvePrepared Nothing Nothing []

resolveModuleWith :: ExportIndex -> Module -> (Resolution, [Diagnostic])
resolveModuleWith = resolveAgainst Nothing

{-| Resolve a prompt's buffer: the statements of the named function may each
    bind a name an earlier statement bound. -}
resolveModuleRebinding :: Maybe Text -> Maybe ExportIndex -> Module -> (Resolution, [Diagnostic])
resolveModuleRebinding rebinds = maybe (resolvePrepared rebinds Nothing []) (resolveAgainst rebinds)

resolveAgainst :: Maybe Text -> ExportIndex -> Module -> (Resolution, [Diagnostic])
resolveAgainst rebinds exports moduleValue =
  let prepared = map (importBindings exports) (moduleImports moduleValue)
   in resolvePrepared rebinds (Just (map fst prepared)) (concatMap snd prepared) moduleValue

resolvePrepared
  :: Maybe Text -> Maybe [[ImportBinding]] -> [Diagnostic] -> Module -> (Resolution, [Diagnostic])
resolvePrepared rebinds prepared importDiagnostics moduleValue =
  let products = runResolver rebinds (resolveUnit prepared moduleValue)
      symbols = producedSymbols products
   in ( Resolution
          { resolutionSymbols = symbols
          , resolutionReferences = producedReferences products
          , resolutionExports = filter isExported symbols
          , resolutionScopes = producedScopes products
          }
      , sortDiagnostics (importDiagnostics <> producedDiagnostics products)
      )

isExported :: Symbol -> Bool
isExported symbol = symbolVisibility symbol /= Private && symbolOrigin symbol == ModuleOrigin

{-| Scope layering runs outermost first: wired-in names first,
    then the implicit prelude module, then the module's own imports and
    declarations. An inner layer shadows an outer one silently. -}
resolveUnit :: Maybe [[ImportBinding]] -> Module -> Resolver ()
resolveUnit prepared moduleValue = do
  declareWiredIn
  inScope $ do
    declarePrelude (moduleImports moduleValue)
    inScope $ do
      case prepared of
        Nothing -> mapM_ (collectPreparedImport . isolatedImportBindings) (moduleImports moduleValue)
        Just bindings -> mapM_ collectPreparedImport bindings
      setReflectionImports (moduleImports moduleValue)
      mapM_ collectDeclaration (moduleDeclarations moduleValue)
      mapM_ walkDeclaration (moduleDeclarations moduleValue)

declareWiredIn :: Resolver ()
declareWiredIn = mapM_ (declareBuiltin TypeSpace) wiredInTypeNames

{-| The implicit prelude import is suppressed by an explicit import of the same
    module, so a module that names it controls exactly what it takes. -}
declarePrelude :: [Located Import] -> Resolver ()
declarePrelude imports
  | any importsPrelude imports = pure ()
  | otherwise = do
      mapM_ (declarePreludeName TypeSpace) preludeTypeNames
      mapM_ (declarePreludeName ValueSpace) preludeValueNames

importsPrelude :: Located Import -> Bool
importsPrelude (Located _ value) = isPreludeModule (locatedValue (importModule value))

collectPreparedImport :: [ImportBinding] -> Resolver ()
collectPreparedImport = mapM_ declare
 where
  declare binding = do
    if bindingNamespace binding == ValueSpace && bindingModuleQualifier binding
      then declareModuleQualifier name
      else declareNamed (bindingNamespace binding) ImportOrigin Private False name
    recordImportedVariants (bindingName binding) (bindingVariants binding)
   where
    name = Located (bindingSpan binding) (bindingName binding)

{-| Collect every module-scope declaration before walking any body, so module
    order cannot change what resolves. -}
collectDeclaration :: Located Declaration -> Resolver ()
collectDeclaration (Located _ declaration) = case declaration of
  BindingDeclaration visibility _ name _ _ _ ->
    declareNamed ValueSpace ModuleOrigin visibility False name
  FunctionDeclaration value ->
    declareNamed ValueSpace ModuleOrigin (functionVisibility value) False (functionName value)
  TypeDeclaration value -> do
    declareNamed TypeSpace ModuleOrigin (typeVisibility value) False (typeName value)
    collectVariants (locatedValue (typeName value)) (typeDefinition value)
  TraitDeclaration value ->
    declareNamed TypeSpace ModuleOrigin (traitVisibility value) False (traitName value)
  ImplDeclaration _ -> pure ()
  MacroDeclaration _ -> pure ()
  {-| A derive declares no namespace entry: its members are checked once at
      the definition by derive checking, never called by name, and a request
      carries no members at all. Both stay visible here so a later slice can
      resolve their member bodies once the rigid treatment exists. -}
  DeriveDeclaration _ -> pure ()
  DeriveImplDeclaration _ -> pure ()
  {-| Every function a foreign block declares is a module-scope name, since the
      declaration is the only definition of it that exists. The block's own
      visibility carries to all of them: they were written together because they
      belong to one library, and exporting them one at a time would let a caller
      reach half of a boundary. -}
  ForeignDeclaration value -> do
    mapM_
      (declareNamed TypeSpace ModuleOrigin (foreignVisibility value) False)
      (foreignTypes value <> foreignCallbackNames value)
    mapM_
      (declareNamed ValueSpace ModuleOrigin (foreignVisibility value) False)
      (foreignValueNames value)
    mapM_
      ( \(Located _ function) ->
          declareNamed ValueSpace ModuleOrigin (foreignVisibility value) False
            (foreignName function)
      )
      (foreignFunctions value)
  InvalidDeclaration -> pure ()
  {-| Attribute names are their own namespace: `@name` never names a value
      or type, and the checker validates every use against the declarations. -}
  AttributeDeclaration _ -> pure ()
  TemplateDeclaration _ -> pure ()

{-| Record candidates under their declaring type before any body is walked. -}
collectVariants :: Text -> Located TypeDefinition -> Resolver ()
collectVariants owner (Located _ definition) = case definition of
  SumDefinition variants -> mapM_ recordVariant variants
  _ -> pure ()
 where
  recordVariant (Located _ variant) = recordVariantSymbol owner (variantName variant)

walkDeclaration :: Located Declaration -> Resolver ()
walkDeclaration (Located spanValue declaration) = case declaration of
  BindingDeclaration _ _ _ annotation value _ -> do
    mapM_ walkType annotation
    walkExpression value
  FunctionDeclaration value -> walkFunction spanValue value
  TypeDeclaration value -> inScopeOver (spanExtent spanValue) $ do
    bindTypeParams (typeTypeParams value)
    mapM_ walkType (typeDerives value)
    walkDefinition (typeDefinition value)
  TraitDeclaration value -> inScopeOver (spanExtent spanValue) $ do
    bindTypeParams (traitTypeParams value)
    bindSelf
    mapM_ walkConstraint (traitConstraints value)
    mapM_ (\(Located at member) -> walkFunction at member) (traitMembers value)
  ImplDeclaration value -> withCanonicalTypes (spanOrigin spanValue /= Nothing) $
    inScopeOver (spanExtent spanValue) $ do
      bindTypeParams (implTypeParams value)
      bindSelf
      walkType (implTrait value)
      walkType (implTarget value)
      mapM_ walkConstraint (implConstraints value)
      mapM_ (\(Located at member) -> walkFunction at member) (implFunctions value)
  MacroDeclaration _ -> pure ()
  {-| A derive's trait resolves like any other reference. Its members walk
      with the derive flag set, so reflection inside resolves while the
      refusal still guards every other position. Member names stay
      undeclared: template functions are never called by name. A request's
      trait and target are ordinary references. -}
  DeriveDeclaration value -> inScopeOver (spanExtent spanValue) $ do
    declareNamed TypeSpace TypeParamOrigin Private False (deriveParameter value)
    walkType (deriveTrait value)
    withDeriveDefinition True $
      mapM_ (\(Located at member) -> walkFunction at member) (deriveFunctions value)
  DeriveImplDeclaration value -> do
    walkType (deriveRequestTrait value)
    walkType (deriveRequestTarget value)
  ForeignDeclaration value -> do
    mapM_ (walkForeignCallback . locatedValue) (foreignCallbacks value)
    mapM_ (walkForeignCallbackGroup . locatedValue) (foreignCallbackGroups value)
    mapM_ (walkForeignFunction . locatedValue) (foreignFunctions value)
  InvalidDeclaration -> pure ()
  AttributeDeclaration _ -> pure ()
  TemplateDeclaration _ -> pure ()

walkForeignCallback :: ForeignCallback -> Resolver ()
walkForeignCallback callback = do
  mapM_ walkType
    [ written
    | Located _ (ForeignCallbackArgument _ _ written _) <- foreignCallbackParameters callback
    ]
  walkType (foreignCallbackResult callback)

{-| A foreign signature's types are resolved like any other, so a type it names
    that does not exist is reported where it is written. There is no body to
    walk: the body is somebody else's. -}
walkForeignFunction :: ForeignFunction -> Resolver ()
walkForeignFunction function = do
  mapM_ (walkParameter . locatedValue) (foreignParameters function)
  walkType (foreignResult function)
 where
  walkParameter parameter = case foreignParameterType parameter of
    Just (Located at (NamedType (ModuleName (owner :| [_])) []))
      | foreignParameterCallbackPassing parameter == Just TrampolinePassing ->
          walkType (Located at (NamedType (ModuleName (owner :| [])) []))
    held -> mapM_ walkType held

walkForeignCallbackGroup :: ForeignCallbackGroup -> Resolver ()
walkForeignCallbackGroup group = mapM_ walkMember (foreignCallbackGroupMembers group)
 where
  walkMember member =
    let Located at name = foreignCallbackMemberType member
     in walkType (Located at (NamedType (ModuleName (name :| [])) []))

{-| A parameter is visible to the defaults of later parameters and to the body,
    which is exactly the left-to-right rule for default arguments. -}
walkFunction :: Span -> Function -> Resolver ()
walkFunction = walkFunctionWith (pure ())

walkFunctionWith :: Resolver () -> Span -> Function -> Resolver ()
walkFunctionWith binders spanValue value = outsideLoops $ inScopeOver (spanExtent spanValue) $ do
  binders
  bindTypeParams (functionTypeParams value)
  mapM_ bindParameter (functionParameters value)
  mapM_ walkType (functionReturn value)
  mapM_ walkConstraint (functionConstraints value)
  again <- bindsAgain (locatedValue (functionName value))
  case functionBody value of
    Just (Located _ (BlockBody block)) | again -> walkRebindingBlock block
    body -> mapM_ walkBody body

{-| A derive's build callback binds its `Field[T, F]` type and `where`
    subjects rigidly, exactly as a compile-time loop does. Only a genuine
    Std.Meta field annotation introduces F, so other function literals keep
    ordinary resolution. -}
callbackBinders :: Function -> Resolver ()
callbackBinders value = do
  inside <- inDeriveDefinition
  when inside $ do
    mapM_ declareReflectedTypeParameter
      [annotation | Located _ held <- functionParameters value, Just annotation <- [parameterType held]]
    mapM_ (declareLoopTypeParameter . constraintSubject . locatedValue) (functionConstraints value)

bindParameter :: Located Parameter -> Resolver ()
bindParameter (Located _ parameter) = do
  mapM_ walkType (parameterType parameter)
  mapM_ walkExpression (parameterDefault parameter)
  declareNamed ValueSpace ParameterOrigin Private False (parameterName parameter)

bindTypeParams :: [Located TypeParam] -> Resolver ()
bindTypeParams parameters = do
  mapM_ (declareNamed TypeSpace TypeParamOrigin Private False . typeParamName . locatedValue) parameters
  mapM_ (mapM_ walkType . typeParamBounds . locatedValue) parameters

bindSelf :: Resolver ()
bindSelf = declareBuiltin TypeSpace "Self"

walkConstraint :: Located Constraint -> Resolver ()
walkConstraint (Located _ value) = do
  walkTypeName (constraintSubject value)
  mapM_ walkType (constraintBounds value)

walkTypeName :: Located Text -> Resolver ()
walkTypeName name = resolveTypeName (locatedSpan name) (locatedValue name)

walkBody :: Located FunctionBody -> Resolver ()
walkBody (Located _ body) = case body of
  BlockBody block -> walkBlock block
  ExpressionBody value -> walkExpression value

walkDefinition :: Located TypeDefinition -> Resolver ()
walkDefinition (Located _ definition) = case definition of
  RecordDefinition fields -> mapM_ walkField fields
  ExtendedRecordDefinition base fields -> walkType base >> mapM_ walkField fields
  RefinedDefinition base _ -> walkType base
  SumDefinition variants -> mapM_ walkVariant variants
  AliasDefinition aliased -> walkType aliased
  InvalidDefinition -> pure ()

walkField :: Located FieldDeclaration -> Resolver ()
walkField (Located _ field) = walkType (fieldType field)

walkVariant :: Located Variant -> Resolver ()
walkVariant (Located _ variant) = case variantPayload variant of
  UnitPayload -> pure ()
  TuplePayload members -> mapM_ walkType members
  RecordPayload fields -> mapM_ walkField fields

{-| A block binding takes effect after its own declaration, so an initializer
    sees the outer binding of the same name rather than the one being declared. -}
walkBlock :: Located Block -> Resolver ()
walkBlock (Located spanValue block) = inScopeOver (delimitedExtent spanValue) $ do
  mapM_ walkStatement (blockStatements block)
  mapM_ walkExpression (blockResult block)

{-| A block each of whose statements may bind a name an earlier one bound. -}
walkRebindingBlock :: Located Block -> Resolver ()
walkRebindingBlock (Located spanValue block) = inScopeOver (delimitedExtent spanValue) $ do
  mapM_ replacing (blockStatements block)
  mapM_ walkExpression (blockResult block)
 where
  replacing located = replacingFrom (unOffset (spanStart (locatedSpan located))) (walkStatement located)

walkStatement :: Located Statement -> Resolver ()
walkStatement (Located spanValue statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ kind name annotation value _)) -> do
    mapM_ walkType annotation
    walkExpression value
    visibleAfter (unOffset (spanEnd spanValue)) (declareNamed ValueSpace LocalOrigin Private (kind == Mutable) name)
  DeclarationStatement other -> walkDeclaration other
  ExpressionStatement value -> walkExpression value
  ReturnStatement value -> mapM_ walkExpression value
  BreakStatement label value -> do
    resolveLoopTarget "break" spanValue label
    mapM_ walkExpression value
  ContinueStatement label -> resolveLoopTarget "continue" spanValue label
  {-| The order is the rule. The subject resolves before anything is bound, the
      fallback is walked while the pattern's names are still absent, and only
      then do those names enter the current scope — where they stay, which is
      what separates this form from `if let`. -}
  LetElseStatement pattern' subject fallback -> do
    walkExpression subject
    walkBlock fallback
    visibleAfter (unOffset (spanEnd spanValue)) (bindPattern pattern')
  {-| A destructuring binding follows the same order an ordinary one does: the
      subject resolves against the scope as it stands, and only then do the
      pattern's names enter it, so `let [x, ..rest] = x` reads the outer `x`. -}
  LetPatternStatement kind pattern' annotation subject -> do
    mapM_ walkType annotation
    walkExpression subject
    visibleAfter (unOffset (spanEnd spanValue)) (bindPatternWith (kind == Mutable) pattern')
  InvalidStatement -> pure ()

walkExpression :: Located Expression -> Resolver ()
walkExpression (Located spanValue expression) = case expression of
  LiteralExpression _ -> pure ()
  NameExpression names -> resolveHead spanValue names
  UnaryExpression _ operand -> walkExpression operand
  BinaryExpression left _ right -> walkExpression left >> walkExpression right
  CallExpression callee arguments -> walkExpression callee >> mapM_ walkExpression arguments
  MemberExpression target member -> do
    walkMemberTarget target
    case locatedValue target of
      NameExpression (first NonEmpty.:| []) -> rejectImportedPath ValuePath spanValue (first NonEmpty.:| [locatedValue member])
      _ -> pure ()
  IndexExpression target index -> walkExpression target >> walkExpression index
  MultiIndexExpression target indices -> walkExpression target >> mapM_ walkExpression indices
  RangeExpression lower _ upper -> mapM_ walkExpression lower >> mapM_ walkExpression upper
  TryExpression target -> walkExpression target
  AwaitExpression target -> walkExpression target
  TupleExpression members -> mapM_ walkExpression members
  ArrayExpression members -> mapM_ walkExpression members
  SetExpression members -> mapM_ walkExpression members
  UnsafeExpression _ body -> walkBlock body
  MacroCall _ arguments -> mapM_ walkExpression arguments
  ScopeExpression body -> walkBlock body
  LambdaExpression value -> walkFunctionWith (callbackBinders value) spanValue value
  TypeApplication target arguments -> do
    walkExpression target
    mapM_ walkType arguments
  RecordExpression path fields -> do
    resolveConstructorPath spanValue path
    mapM_ walkFieldInit fields
  RecordUpdateExpression path source fields -> do
    resolveConstructorPath spanValue path
    walkExpression source
    mapM_ walkFieldInit fields
  BlockExpression block -> walkBlock block
  IfExpression condition thenBlock elseBranch -> do
    walkExpression condition
    walkBlock thenBlock
    mapM_ walkExpression elseBranch
  IfLetExpression pattern' subject thenBlock elseBranch -> do
    walkExpression subject
    inScopeOver (spanningExtent (locatedSpan pattern') (locatedSpan thenBlock)) $ do
      bindPattern pattern'
      walkBlock thenBlock
    mapM_ walkExpression elseBranch
  MatchExpression scrutinee arms -> do
    walkExpression scrutinee
    mapM_ walkArm arms
  WhileExpression label condition body -> do
    walkExpression condition
    insideLoop label (walkBlock body)
  {-| The subject is read again before each turn, so it resolves outside the
      scope the pattern opens; only the body sees what the pattern binds. -}
  WhileLetExpression label pattern' subject body -> do
    walkExpression subject
    insideLoop label $ inScopeOver (spanningExtent (locatedSpan pattern') (locatedSpan body)) $ do
      bindPattern pattern'
      walkBlock body
  LoopExpression label body -> insideLoop label (walkBlock body)
  ForExpression label binder iterated body -> do
    walkExpression iterated
    insideLoop label $ inScopeOver (spanningExtent (locatedSpan binder) (locatedSpan body)) $ do
      bindPattern binder
      walkBlock body
  {-| The source resolves outside the element's scope. Metadata field types and
      `where` subjects bind rigidly before their annotation and body resolve. -}
  ComptimeForExpression loop -> do
    walkExpression (comptimeForSource loop)
    inScopeOver (spanningExtent (locatedSpan (comptimeForElement loop)) (locatedSpan (comptimeForBody loop))) $ do
      declareReflectedTypeParameter (comptimeForType loop)
      mapM_ (declareLoopTypeParameter . constraintSubject . locatedValue)
        (comptimeForConstraints loop)
      walkType (comptimeForType loop)
      mapM_ walkConstraint (comptimeForConstraints loop)
      declareNamed ValueSpace PatternOrigin Private False (comptimeForElement loop)
      walkBlock (comptimeForBody loop)
  InvalidExpression -> pure ()

{-| A field written without a value refers to the binding with the field's own
    name, so the shorthand resolves like any other reference. -}
walkFieldInit :: Located FieldInit -> Resolver ()
walkFieldInit (Located _ field) = case fieldInitValue field of
  Just value -> walkExpression value
  Nothing -> resolveExpressionName (locatedSpan (fieldInitName field)) (locatedValue (fieldInitName field))

walkArm :: Located MatchArm -> Resolver ()
walkArm (Located spanValue arm) = inScopeOver (spanExtent spanValue) $ do
  bindPattern (armPattern arm)
  mapM_ walkExpression (armGuard arm)
  walkExpression (armBody arm)

walkType :: Located TypeSyntax -> Resolver ()
walkType (Located typeSpan value) = case value of
  DynamicType path -> resolveTypePath typeSpan path
  NamedType path arguments -> do
    resolveTypePath typeSpan path
    mapM_ walkType arguments
  ReferenceType _ target -> walkType target
  TupleType members -> mapM_ walkType members
  FunctionType _ inputs result -> mapM_ walkType inputs >> walkType result
  UnsafeType _ target -> walkType target
  UnitType -> pure ()
  TemplateType _ -> pure ()
  InvalidType -> pure ()

{-| A member may qualify a variant with its type, so its bare target retains
    the type fallback that an ordinary value expression deliberately rejects.
    Computed targets use the ordinary expression walk. -}
walkMemberTarget :: Located Expression -> Resolver ()
walkMemberTarget target@(Located spanValue expression) = case expression of
  NameExpression path -> resolveMemberHead spanValue spanValue path
  TypeApplication (Located ownerAt (NameExpression path)) arguments
    | Just _ <- spanOrigin spanValue -> do
        resolveTypePath ownerAt (ModuleName path)
        mapM_ walkType arguments
  _ | Just (headAt, path) <- namedMemberPath target -> resolveMemberHead headAt spanValue path
  _ -> walkExpression target

namedMemberPath :: Located Expression -> Maybe (Span, NonEmpty.NonEmpty Text)
namedMemberPath (Located at expression) = case expression of
  NameExpression path -> Just (at, path)
  MemberExpression target member -> do
    (headAt, path) <- namedMemberPath target
    pure (headAt, path <> pure (locatedValue member))
  _ -> Nothing
