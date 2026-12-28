{-| @Program.Expand.Template — expands compile-time `template`, `extends`, `infer`,
    `only`, `without`, and field comprehensions into standard Pudu declarations
    before name resolution. -}
module Pudu.Frontend.Expand.Template
  ( ShapeFunction (..)
  , collectRefinements
  , collectExportedTemplates
  , collectExportedTypes
  , exportedTraits
  , collectShapeFunctions
  , copiedAtUse
  , expandTemplates
  , expandTemplatesWith
  , expandTemplatesWithImports
  , hasPendingTemplateWork
  ) where

import Control.Applicative ((<|>))
import Control.Monad (filterM, foldM, void, when)
import Data.Char (isAlphaNum, isDigit, isUpper, toLower, toUpper)
import Data.List (sortOn)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust, isNothing)
import Data.Ord (Down (..))
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic
  ( Diagnostic
  , Related (..)
  , Severity (Error)
  , diagnostic
  , mkDiagnosticCode
  , sortDiagnostics
  , withHelp
  , withRelated
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Rewrite (Rewriter (..), rewriteChildren, rewriteFunction)
import Pudu.Frontend.Syntax.Walk (declarationExpressions)
import Pudu.Frontend.Expand.Template.Builtin (isBuiltinTemplate)
import Pudu.Frontend.Expand.ShapeKey (recordKey)
import Pudu.Frontend.Expand.Hygiene (readableName)
import Pudu.Frontend.Expand.Names (FreeName (..), NameUse (..), declarationFreeNames, freeNames)
import Pudu.Frontend.Expand.Template.Rest
  ( Alignment (..), alignRest, elementsOf, holdsSpread, isPacked, packed, written )
import Pudu.Frontend.Expand.Template.Written (Mistake (..), conditionMistakes, nameMistakes)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText, moduleQualifier)
import Pudu.Semantic.Prelude (preludeTraitNames)
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Declaration (..)
  , Expression (..)
  , FieldDeclaration (..)
  , FieldInit (..)
  , Function (..)
  , FunctionBody (..)
  , Foreign (..)
  , ForeignFunction (..)
  , Impl (..)
  , Import (..)
  , Literal (StringValue)
  , Macro (..)
  , Module (..)
  , Parameter (..)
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
  , Visibility (Exported, Private)
  , foreignValueNames
  , shapeBounded
  )
import Pudu.Source (Span, generatedSpan)

{-| An expanded type result: either a normal `TypeSyntax`, or a concrete
    record/sum definition ready to become a nominal `TypeDeclaration`. -}
data Expanded
  = ExpSyntax !(Located TypeSyntax)
  | ExpRecord !Span ![Located FieldDeclaration]
  | ExpSum !Span ![Located Variant]
  deriving stock (Eq, Show)

{-| A shape-bounded function a module can call. An imported one names what it
    reads from its own module by qualifier; `shapeAmbient` holds the names it
    leaves to the language, which mean the same only where nothing hides them. -}
data ShapeFunction = ShapeFunction
  { shapeFunction :: !Function
  , shapeAmbient :: !(Set (NameUse, Text))
  }

data EvalEnv = EvalEnv
  { envTypes :: !(Map Text TypeDeclarationValue)
  , envExtTypes :: !(Map Text TypeDeclarationValue)
  , envExtFns :: !(Map Text ShapeFunction)
  , envHidden :: !(Set Text)
  -- ^ Names bound around the expression, which stop naming a function of `envExtFns`.
  , envDeclared :: !(Set (NameUse, Text))
  -- ^ Names the module declares or imports.
  , envValues :: !(Map Text (Located TypeSyntax))
  , envTemplates :: !(Map Text Template)
  , envBindings :: !(Map Text Expanded)
  , envArgSyntax :: !(Map Text (Located TypeSyntax))
  , envActive :: !(Set Text)
  , envDepth :: !Int
  , envImportLayer :: !(Set Text)
  -- ^ Names only the import layer can resolve: selectively imported items
  -- and `Qualifier.` prefixes. Empty once imported templates are known.
  , envOpen :: !(Set Text)
  -- ^ Type parameters around the declaration, which stand for any type.
  , envRelaxed :: !Bool
  -- ^ Whether an open parameter answers every pattern while matching.
  , envSelf :: !(Maybe (Located TypeSyntax))
  -- ^ The type an implementation is for, which `Self` names in a template.
  }

data EvalState = EvalState
  { stMemo :: !(Map (Text, [Text]) Expanded)
  , stChanged :: !Bool
  , stDiagnosticsRev :: ![Diagnostic]
  , stHoistedRev :: ![Located Declaration]
  , stHoistedMap :: !(Map Text Text)
  , stHoistedTypes :: !(Map Text TypeDeclarationValue)
  , stHoistedFns :: !(Map (Text, [Text]) Text)
  , stHoistedBase :: !Int
  , stHoistedFnBase :: !Int
  , stDeferred :: !Bool
  -- ^ The declaration being expanded reached an import-layer name.
  , stAnyDeferred :: !Bool
  , stShapeNames :: !(Map Text Text)
  -- ^ Record shapes a top-level record declaration names, by key: a nested
  -- shape a template produces is that type, not a generated one.
  }

newtype Eval a = Eval (EvalState -> (a, EvalState))

runEval :: Eval a -> EvalState -> (a, EvalState)
runEval (Eval action) = action

instance Functor Eval where
  fmap f (Eval a) = Eval $ \s -> let (v, s') = a s in (f v, s')

instance Applicative Eval where
  pure v = Eval $ \s -> (v, s)
  Eval f <*> Eval a = Eval $ \s ->
    let (g, s1) = f s
        (x, s2) = a s1
     in (g x, s2)

instance Monad Eval where
  Eval a >>= k = Eval $ \s ->
    let (v, s1) = a s
        Eval b = k v
     in b s1

markChanged :: Eval ()
markChanged = Eval $ \s -> ((), s{stChanged = True})

lookupMemo :: (Text, [Text]) -> Eval (Maybe Expanded)
lookupMemo key = Eval $ \s -> (Map.lookup key (stMemo s), s)

insertMemo :: (Text, [Text]) -> Expanded -> Eval ()
insertMemo key val = Eval $ \s -> ((), s{stMemo = Map.insert key val (stMemo s)})

markDeferred :: Eval ()
markDeferred = Eval $ \s -> ((), s{stDeferred = True})

{-| Run one declaration's expansion; when it reaches an import-layer name,
    discard everything it produced and report `Nothing` so the declaration
    stays as written for the pass that knows the imported templates. -}
deferrable :: Eval a -> Eval (Maybe a)
deferrable (Eval action) = Eval $ \s0 ->
  let (v, s1) = action s0{stDeferred = False}
   in if stDeferred s1
        then (Nothing, s0{stAnyDeferred = True})
        else (Just v, s1)

{-| Whether `name` is introduced by an import rather than this module. -}
fromImportLayer :: EvalEnv -> Text -> Bool
fromImportLayer env name =
  Set.member name layer
    || (not (Text.null qualifier) && Set.member qualifier layer)
 where
  layer = envImportLayer env
  qualifier = fst (Text.breakOnEnd "." name)

{-| Names an import may supply as a template or structural type. -}
importLayerNames :: Module -> Set Text
importLayerNames modVal = Set.fromList (concatMap namesOf (moduleImports modVal))
 where
  namesOf (Located _ imp) = case importItems imp of
    [] -> [maybe (moduleQualifier (locatedValue (importModule imp))) locatedValue (importAlias imp) <> "."]
    items -> map locatedValue items

lookupHoistedType :: Text -> Eval (Maybe TypeDeclarationValue)
lookupHoistedType nm = Eval $ \s -> (Map.lookup nm (stHoistedTypes s), s)

hoistRecord :: Span -> [Located FieldDeclaration] -> Eval (Located TypeSyntax)
hoistRecord rSp fs = Eval $ \s ->
  let sig = recordKey fs
   in case Map.lookup sig (stShapeNames s) <|> Map.lookup sig (stHoistedMap s) of
        Just existingName ->
          (Located rSp (NamedType (ModuleName (existingName :| [])) []), s)
        Nothing ->
          let idx = stHoistedBase s + Map.size (stHoistedMap s) + 1
              freshName = "__PuduTemplate_" <> Text.pack (show idx)
              td =
                TypeDeclarationValue
                  { typeVisibility = Private
                  , typeAttributes = []
                  , typeName = Located rSp freshName
                  , typeTypeParams = []
                  , typeDefinition = Located rSp (RecordDefinition fs)
                  , typeDerives = []
                  }
              decl = Located rSp (TypeDeclaration td)
              s' =
                s
                  { stChanged = True
                  , stHoistedRev = decl : stHoistedRev s
                  , stHoistedMap = Map.insert sig freshName (stHoistedMap s)
                  , stHoistedTypes = Map.insert freshName td (stHoistedTypes s)
                  }
           in (Located rSp (NamedType (ModuleName (freshName :| [])) []), s')

{-| Report an error once for a place, though a condition there is answered for
    every field of a record. -}
reportErr :: Text -> Span -> Text -> Maybe Text -> Eval ()
reportErr = reportWith id

reportWith :: (Diagnostic -> Diagnostic) -> Text -> Span -> Text -> Maybe Text -> Eval ()
reportWith complete code spanVal msg help =
  case mkDiagnosticCode code >>= \c -> diagnostic c Error spanVal msg of
    Nothing -> pure ()
    Just d ->
      let full = complete (maybe d (`withHelp` d) help)
          report s
            | full `elem` stDiagnosticsRev s = s
            | otherwise = s{stDiagnosticsRev = full : stDiagnosticsRev s}
       in Eval $ \s -> ((), report s)

maxTemplateDepth :: Int
maxTemplateDepth = 64

{-| Collect all `export template` declarations from a parsed module before
    template expansion strips them, so importing modules can expand against them. -}
collectExportedTemplates :: Module -> Map Text Template
collectExportedTemplates modVal =
  Map.fromList
    [ (locatedValue (templateName t), t)
    | Located _ (TemplateDeclaration t) <- moduleDeclarations modVal
    , templateVisibility t == Exported
    ]

{-| Collect all `export type` declarations from a module so importing modules
    can apply compile-time templates (`Partial`, `without`, `only`, `&`,
    `ReturnType`, `Params`, etc.) to imported types. -}
{-| The refinement types a module declares, read before expansion lowers
    them to plain records: an importing module must not build the exported
    ones directly, and none of them may name a shape a template generates. -}
collectRefinements :: Module -> Set Text
collectRefinements = localRefinements . moduleDeclarations

localRefinements :: [Located Declaration] -> Set Text
localRefinements decls =
  Set.fromList
    [ locatedValue (typeName td)
    | Located _ (TypeDeclaration td) <- decls
    , isRefinedDefinition (locatedValue (typeDefinition td))
    ]

isRefinedDefinition :: TypeDefinition -> Bool
isRefinedDefinition defn = case defn of
  RefinedDefinition _ _ -> True
  _ -> False

{-| A refinement type is built only by its generated `try` constructor, which
    checks the `where` clause; building it with a record literal or update
    would skip that check. The walk reads the declarations as written, so the
    constructors this pass generates are not among them. -}
checkRefinedConstruction :: Set Text -> [Located Declaration] -> Eval ()
checkRefinedConstruction refined decls
  | Set.null refined = pure ()
  | otherwise =
      mapM_ reject
        [ (sp, name)
        | decl <- decls
        , Located sp expr <- declarationExpressions decl
        , Just name <- [constructedType expr]
        , Set.member name refined
        ]
 where
  constructedType expr = case expr of
    RecordExpression path _ -> Just (moduleNameText path)
    RecordUpdateExpression path _ _ -> Just (moduleNameText path)
    _ -> Nothing
  reject (sp, name) =
    let (qualifier, base) = Text.breakOnEnd "." name
     in reportErr "E1075" sp
          ("`" <> name <> "` is a refinement type and cannot be built directly")
          (Just ("use `" <> qualifier <> "try" <> base <> "(...)`, which checks its `where` clause"))

collectExportedTypes :: [Located Declaration] -> Map Text TypeDeclarationValue
collectExportedTypes decls =
  Map.fromList
    [ (locatedValue (typeName td), td)
    | Located _ (TypeDeclaration td) <- decls
    , typeVisibility td == Exported
    ]

{-| The traits a module exports. -}
exportedTraits :: Module -> Set Text
exportedTraits modVal = Set.fromList
  [ locatedValue (traitName trait)
  | Located _ (TraitDeclaration trait) <- moduleDeclarations modVal
  , traitVisibility trait == Exported
  ]

{-| Expand all `template` declarations, `type B extends A = { ... }`, `only`,
    `without`, conditional `extends ? :`, `infer`, and built-in templates in a
    module before name resolution.

    This pass runs before imported templates are known, so a declaration
    that reaches an imported name is left as written, together with every
    declaration that depends on it, for 'expandTemplatesWithImports'. -}
expandTemplates :: Module -> (Module, [Diagnostic])
expandTemplates modVal = expandInLayer (importLayerNames modVal) (checkWritten modVal) Map.empty Map.empty Map.empty Set.empty Set.empty modVal

{-| Report what is wrong in the templates a module declares, whether or not it
    uses them: a name declared twice, a name with no meaning, and a condition
    on a trait. -}
checkWritten :: Module -> Eval ()
checkWritten modVal = do
  mapM_ repeated (Map.elems (Map.fromListWith (flip (<>)) [(locatedValue (templateName t), [templateName t]) | t <- templates]))
  mapM_ unresolved (concatMap (nameMistakes known) templates)
  checkConditions traits decls
 where
  decls = moduleDeclarations modVal
  templates = [t | Located _ (TemplateDeclaration t) <- decls]
  declared = Set.map snd (Set.filter ((== TypeUse) . fst) (declaredNames modVal))
  known = declared <> Set.fromList (map (locatedValue . templateName) templates)
  own = Set.fromList [locatedValue (traitName trait) | Located _ (TraitDeclaration trait) <- decls]
  traits = own <> (Set.fromList preludeTraitNames `Set.difference` known)
  repeated names = case names of
    first : later -> mapM_ (duplicate (locatedSpan first)) later
    [] -> pure ()
  duplicate earlier (Located at name) = reportWith
    (withRelated (Related earlier "first declared here")) "E2001" at
    ("duplicate declaration of " <> name)
    (Just "rename one declaration; a name may be declared once per scope")
  unresolved mistake = reportErr "E2011" (mistakeSpan mistake)
    ("unresolved type name " <> mistakeName mistake)
    (Just "declare the type, import it, or check the spelling")

{-| Refuse to compare a type with one of these traits. -}
checkConditions :: Set Text -> [Located Declaration] -> Eval ()
checkConditions traits decls
  | Set.null traits = pure ()
  | otherwise = mapM_ refuse (concatMap (conditionMistakes traits . locatedValue) decls)
 where
  refuse mistake = reportErr "E1081" (mistakeSpan mistake)
    ("`" <> readableName (mistakeName mistake) <> "` is a trait, and `extends` compares types")
    (Just ("compare with a type, or require the trait where the value is used, as in `fn name[T: " <> readableName (mistakeName mistake) <> "]`"))

{-| Whether a module still holds template work after 'expandTemplates': it
    deferred a declaration to the import layer, or kept the generic
    declarations such a declaration needs. -}
hasPendingTemplateWork :: Module -> Bool
hasPendingTemplateWork = any needsTemplatePass . moduleDeclarations

{-| Expand templates in a module with an additional map of imported `export
    template` declarations (both unqualified selective imports and qualified
    `Alias.Template` names). -}
expandTemplatesWith :: Map Text Template -> Module -> (Module, [Diagnostic])
expandTemplatesWith importedTemplates = expandTemplatesWithImports Set.empty importedTemplates Map.empty Map.empty Set.empty Set.empty

{-| Expand templates in a module with the names of imported traits, imported
    `export template` declarations, imported `export type` declarations, imported shape-bounded
    functions, the names of imported refinement types, which the module may not
    build directly, and the module's own refinement types, which the local pass
    has already lowered to records. -}
expandTemplatesWithImports
  :: Set Text
  -> Map Text Template
  -> Map Text TypeDeclarationValue
  -> Map Text Function
  -> Set Text
  -> Set Text
  -> Module
  -> (Module, [Diagnostic])
expandTemplatesWithImports importedTraits templates types functions refined lowered modVal =
  expandInLayer Set.empty (checkConditions importedTraits (moduleDeclarations modVal)) templates types functions refined lowered modVal

expandInLayer
  :: Set Text
  -> Eval ()
  -> Map Text Template
  -> Map Text TypeDeclarationValue
  -> Map Text Function
  -> Set Text
  -> Set Text
  -> Module
  -> (Module, [Diagnostic])
expandInLayer importLayer checks importedTemplates suppliedTypes importedFunctions importedRefined lowered modVal =
  let decls = moduleDeclarations modVal
      (importedShaped, importedTypes) = Map.partition (shapeBounded . typeTypeParams) suppliedTypes
      refined = Set.union (localRefinements decls) importedRefined
      hasWork = not (Map.null importedTemplates) || not (Map.null importedFunctions) || not (Map.null importedShaped) || not (Set.null importedRefined) || any needsTemplatePass decls
   in if not hasWork
        then (modVal, [])
        else
          let templates = Map.union (collectTemplates decls) importedTemplates
              extTypes = Map.union (collectExtTypes decls) importedShaped
              extFns = Map.union (Map.map (`ShapeFunction` Set.empty) (collectShapeFunctions decls))
                (Map.map (\fn -> ShapeFunction fn (ambientNames fn)) importedFunctions)
              declared = declaredNames modVal
              valTypes = collectValueTypes decls
              existingHoisted =
                length
                  [ ()
                  | Located _ (TypeDeclaration td) <- decls
                  , "__PuduTemplate_" `Text.isPrefixOf` locatedValue (typeName td)
                  ]
              existingSpecialized =
                length
                  [ ()
                  | Located _ (FunctionDeclaration fn) <- decls
                  , "__PuduExt_" `Text.isPrefixOf` locatedValue (functionName fn)
                  ]
              initState names = EvalState Map.empty False [] [] Map.empty Map.empty Map.empty existingHoisted existingSpecialized False False names
              run names =
                runEval
                  (checks >> checkRefinedConstruction refined decls >> expandAllDecls importLayer templates importedTypes extTypes extFns declared valTypes decls)
                  (initState names)
              (expandedDecls, finalState) = settleShapeNames (Set.union refined lowered) decls run
              allDecls = reverse (stHoistedRev finalState) <> expandedDecls
              findings = sortDiagnostics (reverse (stDiagnosticsRev finalState))
              outMod
                | not (stChanged finalState) && null findings = modVal
                | otherwise = modVal{moduleDeclarations = allDecls}
           in (outMod, findings)

{-| Expand until every record shape a template nests is named by the first
    top-level record declaration with that shape, if there is one, so a
    program can build it: `type Errors = FieldErrorMap[Model]` names the
    `errors` field of `FormState[Model]`. Declarations keep their own
    identity; only generated shapes take a declared name. Refinement types are
    never chosen, since they are built only through their `try` constructor;
    `refinements` names them even after the local pass lowered them to records.
    Naming one shape can change the key of a shape that contains it, so each
    round may name more; a round that names nothing new is the result. -}
settleShapeNames
  :: Set Text
  -> [Located Declaration]
  -> (Map Text Text -> ([Located Declaration], EvalState))
  -> ([Located Declaration], EvalState)
settleShapeNames refinements decls run = go (Set.size owners) Map.empty
 where
  owners =
    Set.fromList
      [ locatedValue (typeName td)
      | Located _ (TypeDeclaration td) <- decls
      , null (typeTypeParams td)
      , not (Set.member (locatedValue (typeName td)) refinements)
      , namesShape (locatedValue (typeDefinition td))
      ]
  namesShape defn = case defn of
    AliasDefinition _ -> True
    RecordDefinition _ -> True
    _ -> False
  go rounds names =
    let result@(expanded, final) = run names
        named =
          Map.fromListWith
            (\_ first -> first)
            [ (recordKey fs, locatedValue (typeName td))
            | Located _ (TypeDeclaration td) <- expanded
            , Set.member (locatedValue (typeName td)) owners
            , RecordDefinition fs <- [locatedValue (typeDefinition td)]
            ]
        fresh = Map.restrictKeys named (Map.keysSet (stHoistedMap final))
     in if rounds <= 0 || Map.null fresh
          then result
          else go (rounds - 1) (Map.union names fresh)

needsTemplatePass :: Located Declaration -> Bool
needsTemplatePass (Located _ decl) = case decl of
  TemplateDeclaration _ -> True
  TypeDeclaration td ->
    shapeBounded (typeTypeParams td)
      || case locatedValue (typeDefinition td) of
          ExtendedRecordDefinition _ _ -> True
          RefinedDefinition _ _ -> True
          AliasDefinition syn -> containsTemplateSyntax syn
          RecordDefinition fs -> any (containsTemplateSyntax . fieldType . locatedValue) fs
          SumDefinition vs -> any variantHasTemplate vs
          InvalidDefinition -> False
  FunctionDeclaration fn -> shapeBounded (functionTypeParams fn) || fnHasTemplate fn
  BindingDeclaration _ _ _ ann _ _ -> maybe False containsTemplateSyntax ann
  TraitDeclaration tr -> any (fnHasTemplate . locatedValue) (traitMembers tr)
  ImplDeclaration im -> any (fnHasTemplate . locatedValue) (implFunctions im)
  _ -> False
 where
  variantHasTemplate (Located _ v) = case variantPayload v of
    UnitPayload -> False
    TuplePayload ts -> any containsTemplateSyntax ts
    RecordPayload fs -> any (containsTemplateSyntax . fieldType . locatedValue) fs
  fnHasTemplate fn =
    any (maybe False containsTemplateSyntax . parameterType . locatedValue) (functionParameters fn)
      || maybe False containsTemplateSyntax (functionReturn fn)

extractExtendsBound :: TypeParam -> Maybe (Located TypeSyntax)
extractExtendsBound tp = case [b | Located _ (TemplateType (ExtendsBoundExpr b)) <- typeParamBounds tp] of
  b : _ -> Just b
  [] -> Nothing

collectExtTypes :: [Located Declaration] -> Map Text TypeDeclarationValue
collectExtTypes decls =
  Map.fromList
    [ (locatedValue (typeName td), td)
    | Located _ (TypeDeclaration td) <- decls
    , shapeBounded (typeTypeParams td)
    ]

{-| The functions whose type parameter is bounded by a shape. Each use becomes
    a copy for its types, so the declaration itself is not compiled. -}
collectShapeFunctions :: [Located Declaration] -> Map Text Function
collectShapeFunctions decls =
  Map.fromList
    [ (locatedValue (functionName fn), fn)
    | Located _ (FunctionDeclaration fn) <- decls
    , shapeBounded (functionTypeParams fn)
    ]

{-| Names a function reads that its own module left as written. -}
ambientNames :: Function -> Set (NameUse, Text)
ambientNames fn = Set.fromList [(freeUse free, single) | free <- freeNames fn, single :| [] <- [freePath free]]

{-| What a module's own declarations and imports name at its top level. -}
declaredNames :: Module -> Set (NameUse, Text)
declaredNames modVal = Set.union (Map.keysSet (declaredVisibility (moduleDeclarations modVal))) (Set.fromList
  [(use, locatedValue item) | Located _ imp <- moduleImports modVal, item <- importItems imp, use <- [ValueUse, TypeUse]])

{-| Each top-level name with whether importers may read it. A variant is read
    where its type is; a macro is expanded only in its own module. -}
declaredVisibility :: [Located Declaration] -> Map (NameUse, Text) Visibility
declaredVisibility decls = Map.fromList (concatMap (named . locatedValue) decls)
 where
  one use visibility name = ((use, locatedValue name), visibility)
  named decl = case decl of
    BindingDeclaration visibility _ name _ _ _ -> [one ValueUse visibility name]
    FunctionDeclaration fn -> [one ValueUse (functionVisibility fn) (functionName fn)]
    TypeDeclaration td -> one TypeUse (typeVisibility td) (typeName td) :
      case locatedValue (typeDefinition td) of
        SumDefinition variants -> [one ValueUse (typeVisibility td) (variantName variant) | Located _ variant <- variants]
        _ -> []
    TraitDeclaration tr -> [one TypeUse (traitVisibility tr) (traitName tr)]
    MacroDeclaration macro -> [one MacroUse Private (macroName macro)]
    ForeignDeclaration foreign' ->
      map (one TypeUse (foreignVisibility foreign')) (foreignTypes foreign')
        <> map (one ValueUse (foreignVisibility foreign'))
          (foreignValueNames foreign' <> map (foreignName . locatedValue) (foreignFunctions foreign'))
    _ -> []

collectValueTypes :: [Located Declaration] -> Map Text (Located TypeSyntax)
collectValueTypes decls =
  Map.fromList
    ( [ (locatedValue nm, ann)
      | Located _ (BindingDeclaration _ _ nm (Just ann) _ _) <- decls
      ]
        <> [ (locatedValue (functionName fn), Located fsp (FunctionType (functionAsync fn) paramTys retTy))
           | Located fsp (FunctionDeclaration fn) <- decls
           , not (shapeBounded (functionTypeParams fn))
           , Just paramTys <- [mapM (parameterType . locatedValue) (functionParameters fn)]
           , Just retTy <- [functionReturn fn]
           ]
    )

containsTemplateSyntax :: Located TypeSyntax -> Bool
containsTemplateSyntax (Located _ syn) = case syn of
  TemplateType _ -> True
  NamedType path args ->
    (not (null args) && isBuiltinTemplate (moduleNameText path)) || any containsTemplateSyntax args
  ReferenceType _ t -> containsTemplateSyntax t
  TupleType ts -> any containsTemplateSyntax ts
  FunctionType _ ps r -> any containsTemplateSyntax ps || containsTemplateSyntax r
  UnsafeType _ t -> containsTemplateSyntax t
  _ -> False

collectTemplates :: [Located Declaration] -> Map Text Template
collectTemplates decls =
  Map.fromList [(locatedValue (templateName t), t) | Located _ (TemplateDeclaration t) <- decls]

{-| Verify that an `export template` does not reference a private local `type`
    declaration in its own module, which would otherwise fail with an
    unactionable `E2011` inside every importer. -}
checkExportedTemplatePrivacy :: Set Text -> Template -> Eval ()
checkExportedTemplatePrivacy privateTypes tmpl
  | Set.null privateTypes = pure ()
  | otherwise = do
      let tname = locatedValue (templateName tmpl)
          paramNames = Set.fromList [locatedValue (templateParamName p) | Located _ p <- templateParams tmpl]
          checkSyn = walkSyn tname paramNames
      mapM_ (\(Located _ p) -> mapM_ checkSyn (templateParamExtends p) >> mapM_ checkSyn (templateParamDefault p)) (templateParams tmpl)
      case locatedValue (templateBody tmpl) of
        TemplateTypeBody syn -> checkSyn syn
        TemplateMatchBody scrut arms -> do
          checkSyn scrut
          mapM_ (\(Located _ arm) -> checkSyn (templateArmBody arm)) arms
 where
  walkSyn tname bound (Located sp syn) = case syn of
    NamedType (ModuleName (nm :| [])) args -> do
      if Set.member nm privateTypes && not (Set.member nm bound)
        then
          reportErr "E1071" sp
            ("exported template `" <> tname <> "` references private type `" <> nm <> "`")
            (Just ("mark `type " <> nm <> "` with `export` so importers can expand `" <> tname <> "`"))
        else pure ()
      mapM_ (walkSyn tname bound) args
    NamedType _ args -> mapM_ (walkSyn tname bound) args
    DynamicType (ModuleName (nm :| []))
      | Set.member nm privateTypes && not (Set.member nm bound) ->
          reportErr "E1071" sp
            ("exported template `" <> tname <> "` references private type `" <> nm <> "`")
            (Just ("mark `type " <> nm <> "` with `export` so importers can expand `" <> tname <> "`"))
    ReferenceType _ inner -> walkSyn tname bound inner
    TupleType ts -> mapM_ (walkSyn tname bound) ts
    FunctionType _ ps ret -> mapM_ (walkSyn tname bound) ps >> walkSyn tname bound ret
    UnsafeType _ inner -> walkSyn tname bound inner
    TemplateType expr -> walkTpl tname bound expr
    _ -> pure ()
  walkTpl tname bound expr = case expr of
    RecordShapeExpr fs -> mapM_ (walkSyn tname bound . fieldType . locatedValue) fs
    ConditionalTypeExpr subj pat th el -> do
      walkSyn tname bound subj
      let patBound = Set.union bound (inferNamesIn pat)
      walkSyn tname bound pat
      walkSyn tname patBound th
      walkSyn tname bound el
    InferTypeExpr _ mBound -> mapM_ (walkSyn tname bound) mBound
    WithoutTypeExpr t _ -> walkSyn tname bound t
    OnlyTypeExpr t _ -> walkSyn tname bound t
    MapFieldsTypeExpr (Located _ k) t mFlt v -> do
      walkSyn tname bound t
      let bound' = Set.insert k bound
      case mFlt of
        Just (FilterExtends _ s p) -> walkSyn tname bound' s >> walkSyn tname bound' p
        _ -> pure ()
      walkSyn tname bound' v
    FieldLookupTypeExpr t _ -> walkSyn tname bound t
    VariadicFnTypeExpr _ mP r ->
      let bound' = maybe bound (\(Located _ p) -> Set.insert p bound) mP
       in walkSyn tname bound' r
    ExtendsBoundExpr b -> walkSyn tname bound b
    MergeTypeExpr a b -> walkSyn tname bound a >> walkSyn tname bound b
    SpreadTypeExpr inner -> walkSyn tname bound inner
    KeySetTypeExpr _ -> pure ()
    TypeOfExpr _ -> pure ()
    StringLiteralTypeExpr _ -> pure ()
  inferNamesIn (Located _ syn) = case syn of
    TemplateType (InferTypeExpr (Located _ nm) mB) ->
      Set.insert nm (maybe Set.empty inferNamesIn mB)
    TemplateType (RecordShapeExpr fs) ->
      Set.unions (map (inferNamesIn . fieldType . locatedValue) fs)
    NamedType _ args -> Set.unions (map inferNamesIn args)
    TupleType ts -> Set.unions (map inferNamesIn ts)
    FunctionType _ ps r -> Set.unions (inferNamesIn r : map inferNamesIn ps)
    ReferenceType _ inner -> inferNamesIn inner
    _ -> Set.empty

{-| An exported declaration bounded by a shape is copied into the modules that
    use it, so everything it reads from its own module must be exported as well. -}
checkExportedReach :: Map (NameUse, Text) Visibility -> Text -> Text -> [FreeName] -> Eval ()
checkExportedReach visibility form owner names = mapM_ report (Map.toList private)
 where
  private = Map.fromListWith (\_ first -> first)
    [ (key, freeSpan free)
    | free <- names
    , Just (key, Private) <- [declared free]
    ]
  {-| A value position reads a value, then the type that owns a member. -}
  declared free =
    let top = NonEmpty.head (freePath free)
        found use = (,) (use, top) <$> Map.lookup (use, top) visibility
     in case freeUse free of
          ValueUse -> found ValueUse <|> found TypeUse
          use -> found use
  exported = "exported " <> form <> " `" <> owner <> "` "
  report ((use, name), at) = case use of
    MacroUse -> reportErr "E1071" at
      (exported <> "uses macro `" <> name <> "`, which only this module expands")
      (Just "write what the macro stands for")
    _ -> reportErr "E1071" at
      (exported <> "reads private `" <> name <> "`")
      (Just ("mark `" <> name <> "` with `export` so importers can use `" <> owner <> "`"))

{-| Whether each use of a declaration becomes a copy for the types it names, so
    expansion takes the declaration itself out of the module. -}
copiedAtUse :: Declaration -> Bool
copiedAtUse decl = case decl of
  TemplateDeclaration _ -> True
  TypeDeclaration td -> shapeBounded (typeTypeParams td)
  FunctionDeclaration fn -> shapeBounded (functionTypeParams fn)
  _ -> False

{-| Expand declarations in order, updating the known `type` table incrementally
    so later `type` declarations can `extends` or apply templates to earlier ones.

    A declaration that reaches an import-layer name is kept as written, and so
    is every later one that reads it, since its raw definition stays in the
    type table. When any declaration is deferred, the local templates and
    `extends`-generic declarations stay too, for the import pass to apply. -}
expandAllDecls
  :: Set Text
  -> Map Text Template
  -> Map Text TypeDeclarationValue
  -> Map Text TypeDeclarationValue
  -> Map Text ShapeFunction
  -> Set (NameUse, Text)
  -> Map Text (Located TypeSyntax)
  -> [Located Declaration]
  -> Eval [Located Declaration]
expandAllDecls importLayer templates importedTypes extTypes extFns declared valTypes decls = do
  let localTypes =
        Map.fromList
          [ (locatedValue (typeName td), td)
          | Located _ (TypeDeclaration td) <- decls
          , not (shapeBounded (typeTypeParams td))
          ]
      rawTypes = Map.union localTypes importedTypes
      privateLocalTypes =
        Set.fromList
          [ locatedValue (typeName td)
          | Located _ (TypeDeclaration td) <- decls
          , typeVisibility td == Private
          ]
  expanded <- go rawTypes [] decls
  resolved <- Eval $ \s -> (not (stAnyDeferred s), s)
  when resolved $
    void (deferrable (mapM_ (checkAtBound (mkEnv rawTypes)) [fn | Located _ (FunctionDeclaration fn) <- decls]))
  anyDeferred <- Eval $ \s -> (stAnyDeferred s, s)
  if not anyDeferred
    then do
      mapM_ (checkExportedTemplatePrivacy privateLocalTypes)
        [t | Located _ (TemplateDeclaration t) <- decls, templateVisibility t == Exported]
      let reach = checkExportedReach (declaredVisibility decls)
      sequence_ [reach "function" (locatedValue (functionName fn)) (freeNames fn) | fn <- Map.elems (collectShapeFunctions decls), functionVisibility fn == Exported]
      sequence_ [reach "type" (locatedValue (typeName td)) (declarationFreeNames td) | td <- Map.elems (collectExtTypes decls), typeVisibility td == Exported]
    else pure ()
  pure (if anyDeferred then expanded <> filter (copiedAtUse . locatedValue) decls else expanded)
 where
  mkEnv tm = EvalEnv tm extTypes extFns Set.empty declared valTypes templates Map.empty Map.empty Set.empty 0 importLayer Set.empty False Nothing
  step typeMap acc rest loc expansion = do
    result <- deferrable expansion
    case result of
      Just (typeMap', decl') -> go typeMap' (decl' : acc) rest
      Nothing -> go typeMap (loc : acc) rest
  go _ acc [] = pure (reverse acc)
  go typeMap acc (loc@(Located sp decl) : rest) = case decl of
    TemplateDeclaration _ -> do
      markChanged
      go typeMap acc rest
    TypeDeclaration td
      | shapeBounded (typeTypeParams td) -> do
          markChanged
          go typeMap acc rest
      | otherwise -> step typeMap acc rest loc $ do
          td' <- expandTypeDecl (withOpen (typeTypeParams td) (mkEnv typeMap)) td
          pure (Map.insert (locatedValue (typeName td')) td' typeMap, Located sp (TypeDeclaration td'))
    FunctionDeclaration fn
      | shapeBounded (functionTypeParams fn) -> do
          markChanged
          go typeMap acc rest
      | otherwise -> step typeMap acc rest loc $ do
          fn' <- expandFunction (mkEnv typeMap) fn
          pure (typeMap, Located sp (FunctionDeclaration fn'))
    BindingDeclaration vis bk nm ann expr attrs -> step typeMap acc rest loc $ do
      let env = mkEnv typeMap
      ann' <- mapM (evalToSyntax env) ann
      expr' <- expandExpr env expr
      pure (typeMap, Located sp (BindingDeclaration vis bk nm ann' expr' attrs))
    TraitDeclaration tr -> step typeMap acc rest loc $ do
      let env = withSelf (withOpen (traitTypeParams tr) (mkEnv typeMap))
      members' <- mapM (\(Located msp fn) -> Located msp <$> expandFunction env fn) (traitMembers tr)
      pure (typeMap, Located sp (TraitDeclaration tr{traitMembers = members'}))
    ImplDeclaration im -> step typeMap acc rest loc $ do
      let env = (withSelf (withOpen (implTypeParams im) (mkEnv typeMap))){envSelf = Just (implTarget im)}
      fns' <- mapM (\(Located fsp fn) -> Located fsp <$> expandFunction env fn) (implFunctions im)
      pure (typeMap, Located sp (ImplDeclaration im{implFunctions = fns'}))
    _ -> go typeMap (loc : acc) rest

{-| Add declared type parameters to the open ones. -}
withOpen :: [Located TypeParam] -> EvalEnv -> EvalEnv
withOpen params env =
  env{envOpen = Set.union (Set.fromList [locatedValue (typeParamName p) | Located _ p <- params]) (envOpen env)}

{-| `Self` stands for any type in a trait. In an implementation it is the
    target, bound by `bindSelf`, and only what is read from it stays open. -}
withSelf :: EvalEnv -> EvalEnv
withSelf env = env{envOpen = Set.insert "Self" (envOpen env)}

-- | A function's own type parameters are open inside it.
expandFunction :: EvalEnv -> Function -> Eval Function
expandFunction outer fn =
  rewriteFunction (templateRewriter (withOpen (functionTypeParams fn) outer)) fn

templateRewriter :: EvalEnv -> Rewriter Eval
templateRewriter env = Rewriter
  { onExpression = expandExpr env
  , onType = evalToSyntax env
  , onPattern = pure
  , onFunction = expandFunction env
  , under = \names -> templateRewriter (hiding names env)
  }

hiding :: [Text] -> EvalEnv -> EvalEnv
hiding names env = env{envHidden = Set.union (Set.fromList names) (envHidden env)}

{-| The shape-bounded function an expression names where it is written, by its
    own name or through the module that exports it. -}
shapeFunctionAt :: EvalEnv -> Located Expression -> Maybe (Text, ShapeFunction)
shapeFunctionAt env (Located _ callee) = case callee of
  NameExpression (name :| []) -> named name name
  MemberExpression (Located _ (NameExpression (qualifier :| []))) member ->
    named qualifier (qualifier <> "." <> locatedValue member)
  _ -> Nothing
 where
  named top name
    | Set.member top (envHidden env) = Nothing
    | otherwise = (,) name <$> Map.lookup name (envExtFns env)

-- | A use of a shape-bounded function becomes its copy for the types written.
expandExpr :: EvalEnv -> Located Expression -> Eval (Located Expression)
expandExpr env loc@(Located sp expr) = case expr of
  TypeApplication callee typeArgs
    | Just found <- shapeFunctionAt env callee -> specialized (locatedSpan callee) found typeArgs
  {-| Brackets after a name read as an index until the name is known. -}
  IndexExpression callee index
    | Just found <- shapeFunctionAt env callee
    , Just typeArg <- writtenType index -> specialized (locatedSpan callee) found [typeArg]
  MultiIndexExpression callee indices
    | Just found <- shapeFunctionAt env callee
    , Just typeArgs <- mapM writtenType indices -> specialized (locatedSpan callee) found typeArgs
  _ | Just (name, ShapeFunction fn _) <- shapeFunctionAt env loc -> do
        let params = Text.intercalate ", " [locatedValue (typeParamName p) | Located _ p <- functionTypeParams fn]
            shown = readableName name
        reportErr "E1072" sp ("`" <> shown <> "` needs its type argument written")
          (Just ("write `" <> shown <> "[" <> params <> "]` with the type it is used for"))
        pure (Located sp InvalidExpression)
    | otherwise -> rewriteChildren (templateRewriter env) loc
 where
  specialized calleeSp (name, shape) typeArgs = do
    markChanged
    specializedName <- specializeExtFn env sp name shape typeArgs
    pure (Located calleeSp (NameExpression (specializedName :| [])))

{-| The type an index spells, when it is written as one. -}
writtenType :: Located Expression -> Maybe (Located TypeSyntax)
writtenType (Located sp expr) = Located sp <$> case expr of
  NameExpression path -> Just (NamedType (ModuleName path) [])
  MemberExpression (Located _ (NameExpression (qualifier :| []))) member ->
    Just (NamedType (ModuleName (qualifier :| [locatedValue member])) [])
  IndexExpression (Located _ (NameExpression path)) index -> NamedType (ModuleName path) . pure <$> writtenType index
  MultiIndexExpression (Located _ (NameExpression path)) indices -> NamedType (ModuleName path) <$> mapM writtenType indices
  _ -> Nothing

{-| The copy of a shape-bounded function for the types a call writes. Its own
    parameters are gone from the copy, and so are the bounds on them: the body
    is checked for the types themselves. -}
specializeExtFn :: EvalEnv -> Span -> Text -> ShapeFunction -> [Located TypeSyntax] -> Eval Text
specializeExtFn env callSpan fnName (ShapeFunction extFn ambient) typeArgs = do
  evaledArgs <- mapM (evalOpened env) typeArgs
  let sigKey = (fnName, map (Text.pack . show . locatedValue . expandedToSyntax callSpan) evaledArgs)
  existing <- Eval $ \s -> (Map.lookup sigKey (stHoistedFns s), s)
  case existing of
    Just existingName -> pure existingName
    Nothing -> do
      let tparams = functionTypeParams extFn
      if length tparams /= length evaledArgs
        then do
          reportErr "E1072" callSpan
            ("function `" <> readableName fnName <> "` expects " <> Text.pack (show (length tparams)) <> " type argument(s)")
            Nothing
          pure fnName
        else do
          boundRes <- checkExtTypeParams env callSpan (zip tparams evaledArgs) Map.empty
          case boundRes of
            Nothing -> pure fnName
            Just bindings -> do
              idx <- Eval $ \s -> (stHoistedFnBase s + Map.size (stHoistedFns s) + 1, s)
              mapM_ reportHidden (take 1 (Set.toList (Set.intersection ambient (envDeclared env))))
              let specName = "__PuduExt_" <> locatedValue (functionName extFn) <> "_" <> Text.pack (show idx)
              -- Named before its body is expanded, so a recursive call finds this copy.
              Eval $ \s -> ((), s{stHoistedFns = Map.insert sigKey specName (stHoistedFns s)})
              let
                  fnEnv = env
                    { envBindings = Map.union bindings (envBindings env)
                    , envDepth = envDepth env + 1
                    , envHidden = Set.empty }
              -- Preserve nominal names when binding parameters in signatures
              rawArgSyntaxes <- mapM (evalToSyntax env) typeArgs
              let synBindings = Map.fromList [(locatedValue (typeParamName tp), ExpSyntax argSyn) | (Located _ tp, argSyn) <- zip tparams rawArgSyntaxes]
                  sigEnv = fnEnv{envBindings = Map.union synBindings (envBindings fnEnv)}
              copied <- rewriteFunction (templateRewriter sigEnv) extFn
              let specFn =
                    copied
                      { functionVisibility = Private
                      , functionName = Located callSpan specName
                      , functionTypeParams = []
                      , functionConstraints = []
                      , functionAttributes = []
                      }
                  decl = Located callSpan (FunctionDeclaration specFn)
              Eval $ \s ->
                ( specName
                , s
                    { stChanged = True
                    , stHoistedRev = decl : stHoistedRev s
                    }
                )

 where
  reportHidden (_, name) = reportErr "E1072" callSpan
    ("`" <> readableName fnName <> "` reads the built-in `" <> name <> "`, which this module names itself")
    (Just ("rename `" <> name <> "` in this module"))

{-| Make the copy of a shape-bounded function for its own bounds, so its body
    is checked where it is written, used or not. A bound satisfies itself, and
    a body that is right for it reads only what every admitted type has. A
    function with a parameter no single type stands for has no such copy. -}
checkAtBound :: EvalEnv -> Function -> Eval ()
checkAtBound env fn = case mapM boundType (functionTypeParams fn) of
  Just bounds | not (null bounds), null (functionConstraints fn) -> do
    let named = zip (map (locatedValue . typeParamName . locatedValue) (functionTypeParams fn)) bounds
    held <- foldM (\known (name, bound) -> do
      value <- evalType env{envBindings = known} bound
      pure (Map.insert name value known)) (envBindings env) named
    let boundEnv = env{envBindings = held}
        admits (name, bound) = maybe False (\value -> isJust (matchTypePat boundEnv bound value held)) (Map.lookup name held)
    when (all admits named) $
      void (specializeExtFn boundEnv (locatedSpan (functionName fn)) (locatedValue (functionName fn)) (ShapeFunction fn Set.empty) bounds)
  _ -> pure ()
 where
  boundType (Located _ param) = case typeParamBounds param of
    [Located _ (TemplateType (ExtendsBoundExpr bound))] | isWhole bound -> Just bound
    _ -> Nothing

{-| Whether a bound spells one type, with nothing in it left to be matched. -}
isWhole :: Located TypeSyntax -> Bool
isWhole (Located _ syntax) = case syntax of
  NamedType path args -> moduleNameText path /= "_" && all isWhole args
  UnitType -> True
  TupleType members -> all isWhole members
  ReferenceType _ inner -> isWhole inner
  FunctionType _ parameters result -> all isWhole (result : parameters)
  TemplateType (RecordShapeExpr fields) -> all (isWhole . fieldType . locatedValue) fields
  TemplateType (MergeTypeExpr left right) -> isWhole left && isWhole right
  _ -> False

checkExtTypeParams
  :: EvalEnv
  -> Span
  -> [(Located TypeParam, Expanded)]
  -> Map Text Expanded
  -> Eval (Maybe (Map Text Expanded))
checkExtTypeParams _ _ [] acc = pure (Just acc)
checkExtTypeParams env callSpan ((Located _ tp, arg) : rest) acc = do
  let pname = locatedValue (typeParamName tp)
      accWithParam = Map.insert pname arg acc
  case extractExtendsBound tp of
    Nothing -> checkExtTypeParams env callSpan rest accWithParam
    Just boundPat ->
      case matchTypePat env{envBindings = accWithParam} boundPat arg accWithParam of
        Just matched -> checkExtTypeParams env callSpan rest matched
        Nothing -> do
          reportErr "E1072" callSpan
            ("type argument for `" <> pname <> "` does not satisfy its `extends` bound")
            (Just "ensure the type satisfies the required fields, mutability, and telescopic constraints")
          pure Nothing

expandTypeDecl :: EvalEnv -> TypeDeclarationValue -> Eval TypeDeclarationValue
expandTypeDecl env td = case locatedValue (typeDefinition td) of
  ExtendedRecordDefinition base extra -> do
    markChanged
    baseExp <- evalType env base
    case baseExp of
      ExpRecord _ baseFields -> do
        merged <- mergeRecordFields (locatedSpan base) baseFields extra
        pure td{typeDefinition = Located (locatedSpan (typeDefinition td)) (RecordDefinition merged)}
      _ -> do
        reportErr "E1070" (locatedSpan base)
          "extends base must be a record type"
          (Just "only record types can be extended with `type Name extends Base = { ... }`")
        pure td{typeDefinition = Located (locatedSpan (typeDefinition td)) InvalidDefinition}
  AliasDefinition syn -> case locatedValue syn of
    {-| A plain alias to an existing nominal type (such as `type City = Address`
        or `type IntBox = Box[Int]`) must stay an alias rather than copying the
        target's fields into a brand-new nominal record type. -}
    NamedType path args
      | not (Map.member (moduleNameText path) (envTemplates env))
      , not (Map.member (moduleNameText path) (envExtTypes env))
      , not (isBuiltinTemplate (moduleNameText path))
      , not (fromImportLayer env (moduleNameText path)) -> do
          args' <- mapM (evalToSyntax env) args
          pure td{typeDefinition = Located (locatedSpan (typeDefinition td)) (AliasDefinition (Located (locatedSpan syn) (NamedType path args')))}
    _ -> do
      expanded <- evalType env{envActive = Set.insert (locatedValue (typeName td)) (envActive env)} syn
      case expanded of
        ExpRecord sp fs -> do
          markChanged
          pure td{typeDefinition = Located sp (RecordDefinition fs)}
        ExpSum sp vs -> do
          markChanged
          pure td{typeDefinition = Located sp (SumDefinition vs)}
        ExpSyntax syn' ->
          pure td{typeDefinition = Located (locatedSpan syn') (AliasDefinition (written syn'))}
  RecordDefinition fs -> do
    fs' <- mapM (expandFieldDecl env) fs
    pure td{typeDefinition = Located (locatedSpan (typeDefinition td)) (RecordDefinition fs')}
  SumDefinition vs -> do
    vs' <- mapM (expandVariant env) vs
    pure td{typeDefinition = Located (locatedSpan (typeDefinition td)) (SumDefinition vs')}
  RefinedDefinition baseTy predExpr -> do
    markChanged
    baseSyn <- evalToSyntax env baseTy
    let defSp = locatedSpan (typeDefinition td)
        tname = locatedValue (typeName td)
        valField = Located defSp (FieldDeclaration False [] (Located defSp "value") baseSyn)
        ctorDecl = buildRefinedCtorDecl defSp (typeVisibility td) tname baseSyn predExpr
    hoistDecl ctorDecl
    pure td{typeDefinition = Located defSp (RecordDefinition [valField])}
  InvalidDefinition -> pure td

expandFieldDecl :: EvalEnv -> Located FieldDeclaration -> Eval (Located FieldDeclaration)
expandFieldDecl env (Located sp fd) = do
  ty' <- evalToSyntax env (fieldType fd)
  pure (Located sp fd{fieldType = ty'})

expandVariant :: EvalEnv -> Located Variant -> Eval (Located Variant)
expandVariant env (Located sp v) = do
  payload' <- case variantPayload v of
    UnitPayload -> pure UnitPayload
    TuplePayload ts -> TuplePayload <$> mapM (evalToSyntax env) ts
    RecordPayload fs -> RecordPayload <$> mapM (expandFieldDecl env) fs
  pure (Located sp v{variantPayload = payload'})

mergeRecordFields :: Span -> [Located FieldDeclaration] -> [Located FieldDeclaration] -> Eval [Located FieldDeclaration]
mergeRecordFields _ base extra = do
  let baseNames = Set.fromList [locatedValue (fieldName (locatedValue f)) | f <- base]
  checked <- foldM (checkOne baseNames) [] extra
  pure (base <> reverse checked)
 where
  checkOne seen acc f@(Located sp fd) =
    let nm = locatedValue (fieldName fd)
     in if Set.member nm seen
          then do
            reportErr "E1070" sp
              ("field `" <> nm <> "` collides with an inherited field from the extended record")
              (Just ("rename the field or remove it from the base using `Base without { " <> nm <> " }`"))
            pure acc
          else pure (f : acc)

{-| Evaluate a `Located TypeSyntax` into an `Expanded` value, normalizing
    template applications, record algebra (`only`/`without`), conditional types
    (`extends ? :`), and field comprehensions. -}
evalType :: EvalEnv -> Located TypeSyntax -> Eval Expanded
evalType env loc@(Located sp syn)
  | Just target <- envSelf env = do
      bound <- bindSelf env{envSelf = Nothing} target
      evalType bound loc
  | envDepth env > maxTemplateDepth = do
      reportErr "E1074" sp "template expansion depth limit exceeded"
        (Just "simplify recursive template nesting or break the cycle with a nominal type")
      pure (ExpSyntax (Located sp InvalidType))
  | otherwise = case syn of
      NamedType path args -> evalNamedType env sp path args
      ReferenceType m inner -> do
        inner' <- evalToSyntax env inner
        pure (ExpSyntax (Located sp (ReferenceType m inner')))
      TupleType ts -> do
        flattened <- expandTupleElems env ts
        pure (ExpSyntax (if holdsSpread ts then packed sp flattened else written (packed sp flattened)))
      FunctionType isAsync ps r -> do
        ps' <- mapM (evalToSyntax env) ps
        r' <- evalToSyntax env r
        pure (ExpSyntax (Located sp (FunctionType isAsync ps' r')))
      UnsafeType caps inner -> do
        inner' <- evalToSyntax env inner
        pure (ExpSyntax (Located sp (UnsafeType caps inner')))
      TemplateType expr -> do
        markChanged
        evalTemplateExpr env sp expr
      _ -> pure (ExpSyntax loc)

{-| Read `Self` as an implementation's target. It is bound where a template is
    evaluated, so a signature keeps the `Self` it was written with. -}
bindSelf :: EvalEnv -> Located TypeSyntax -> Eval EvalEnv
bindSelf env target = do
  value <- evalType env target
  syntax <- evalToSyntax env target
  pure env
    { envBindings = Map.insert "Self" value (envBindings env)
    , envArgSyntax = Map.insert "Self" syntax (envArgSyntax env)
    }

evalToSyntax :: EvalEnv -> Located TypeSyntax -> Eval (Located TypeSyntax)
evalToSyntax env loc@(Located sp syn) = case syn of
  NamedType path [] ->
    let name = moduleNameText path
     in case Map.lookup name (envArgSyntax env) of
          Just origSyn -> pure origSyn
          Nothing
            | Map.member name (envBindings env)
                || Map.member name (envTemplates env) ->
                evalType env loc >>= expandedToSyntaxM sp
            | otherwise -> pure loc
  NamedType path args ->
    let name = moduleNameText path
     in if Map.member name (envTemplates env) || Map.member name (envExtTypes env) || isBuiltinTemplate name
          then evalType env loc >>= expandedToSyntaxM sp
          else do
            args' <- mapM (evalToSyntax env) args
            pure (Located sp (NamedType path args'))
  ReferenceType m inner -> do
    inner' <- evalToSyntax env inner
    pure (Located sp (ReferenceType m inner'))
  TupleType ts -> do
    flattened <- expandTupleElems env ts
    pure (written (packed sp flattened))
  FunctionType isAsync ps r -> do
    ps' <- mapM (evalToSyntax env) ps
    r' <- evalToSyntax env r
    pure (Located sp (FunctionType isAsync ps' r'))
  UnsafeType caps inner -> do
    inner' <- evalToSyntax env inner
    pure (Located sp (UnsafeType caps inner'))
  TemplateType _ -> evalType env loc >>= expandedToSyntaxM sp
  _ -> pure loc

expandedToSyntaxM :: Span -> Expanded -> Eval (Located TypeSyntax)
expandedToSyntaxM sp res = case res of
  ExpSyntax s -> pure (written s)
  ExpRecord rSp fs -> hoistRecord rSp fs
  ExpSum _ _ -> pure (Located sp InvalidType)

expandedToSyntax :: Span -> Expanded -> Located TypeSyntax
expandedToSyntax sp res = case res of
  ExpSyntax s -> written s
  ExpRecord rSp fs -> Located rSp (TemplateType (RecordShapeExpr fs))
  ExpSum _ _ -> Located sp InvalidType

evalNamedType :: EvalEnv -> Span -> ModuleName -> [Located TypeSyntax] -> Eval Expanded
evalNamedType env sp path args =
  let name = moduleNameText path
   in case (args, Map.lookup name (envBindings env)) of
        ([], Just bound) -> pure bound
        _ -> case Map.lookup name (envTemplates env) of
          Just tmpl -> do
            markChanged
            evalUserTemplate env sp tmpl args
          Nothing
            | Just extTd <- Map.lookup name (envExtTypes env) -> do
                markChanged
                evalExtTypeDecl env sp extTd args
            | not (null args) && isBuiltinTemplate name -> do
                markChanged
                evalBuiltinTemplate env sp name args
            | not (Map.member name (envTypes env)) && fromImportLayer env name -> do
                markDeferred
                pure (ExpSyntax (Located sp (NamedType path args)))
            | null args -> do
                hoisted <- lookupHoistedType name
                case Map.lookup name (envTypes env) <|> hoisted of
                  Just td
                    | Set.member name (envActive env) ->
                        pure (ExpSyntax (Located sp (NamedType path [])))
                    | otherwise -> resolveNominalDef env sp name td
                  Nothing -> pure (ExpSyntax (Located sp (NamedType path [])))
            | otherwise -> do
                hoisted <- lookupHoistedType name
                case Map.lookup name (envTypes env) <|> hoisted of
                  Just td
                    | not (Set.member name (envActive env))
                    , length (typeTypeParams td) == length args ->
                        evalExtTypeDecl env{envActive = Set.insert name (envActive env)} sp td args
                  _ -> do
                    args' <- mapM (evalToSyntax env) args
                    pure (ExpSyntax (Located sp (NamedType path args')))

{-| Evaluate a type that is about to be read as a record, a sum, or a function.
    A lookup or an `infer` answers a declared type by its name, so the name is
    followed to its declaration here. -}
evalOpened :: EvalEnv -> Located TypeSyntax -> Eval Expanded
evalOpened env target = evalType env target >>= openExpanded env

openExpanded :: EvalEnv -> Expanded -> Eval Expanded
openExpanded env expanded = case expanded of
  ExpSyntax carried
    | Located at (NamedType path args) <- written carried -> do
        generated <- lookupHoistedType (moduleNameText path)
        if Map.member (moduleNameText path) (envTypes env) || isJust generated
          then evalNamedType env{envBindings = Map.empty, envArgSyntax = Map.empty} at path args
          else pure (ExpSyntax (written carried))
    | otherwise -> pure (ExpSyntax (written carried))
  _ -> pure expanded

resolveNominalDef :: EvalEnv -> Span -> Text -> TypeDeclarationValue -> Eval Expanded
resolveNominalDef env sp name td = case locatedValue (typeDefinition td) of
  RecordDefinition fs -> pure (ExpRecord sp fs)
  SumDefinition vs -> pure (ExpSum sp vs)
  ExtendedRecordDefinition base extra -> do
    baseExp <- evalType env{envActive = Set.insert name (envActive env), envDepth = envDepth env + 1} base
    case baseExp of
      ExpRecord _ bfs -> do
        merged <- mergeRecordFields sp bfs extra
        pure (ExpRecord sp merged)
      _ -> pure (ExpSyntax (Located sp (NamedType (ModuleName (name :| [])) [])))
  AliasDefinition syn ->
    evalType env{envActive = Set.insert name (envActive env), envDepth = envDepth env + 1} syn
  RefinedDefinition baseTy _ ->
    pure (ExpRecord sp [Located sp (FieldDeclaration False [] (Located sp "value") baseTy)])
  InvalidDefinition -> pure (ExpSyntax (Located sp InvalidType))

evalTemplateExpr :: EvalEnv -> Span -> TemplateTypeExpr -> Eval Expanded
evalTemplateExpr env sp expr = case expr of
  RecordShapeExpr fs -> do
    fs' <- mapM (expandFieldDecl env) fs
    pure (ExpRecord sp fs')
  WithoutTypeExpr target keyTarget -> do
    base <- evalOpened env target
    keys <- resolveKeys env sp keyTarget
    applyKeyFilter False sp base keys
  OnlyTypeExpr target keyTarget -> do
    base <- evalOpened env target
    keys <- resolveKeys env sp keyTarget
    applyKeyFilter True sp base keys
  ConditionalTypeExpr subj pat thenTy elseTy -> do
    subjExp <- evalType env subj
    {-| The argument as written names a declared type its value has opened. A
        packed rest has no such name, and reading it unpacked would split it. -}
    let subjArg = case (locatedValue subj, subjExp) of
          (_, ExpSyntax (Located _ carried)) | isPacked carried -> Nothing
          (NamedType p [], _) -> ExpSyntax <$> Map.lookup (moduleNameText p) (envArgSyntax env)
          _ -> Nothing
    answer <- answerPattern env sp $ \e ->
      matchTypePat e pat subjExp Map.empty
        <|> (subjArg >>= \argExp -> matchTypePat e pat argExp Map.empty)
    case answer of
      Undecided -> pure (ExpSyntax (Located sp InvalidType))
      Matched inferred ->
        let env' = env
              { envBindings = Map.union inferred (envBindings env)
              , envArgSyntax = Map.withoutKeys (envArgSyntax env) (Map.keysSet inferred)
              , envDepth = envDepth env + 1
              }
         in evalType env' thenTy
      Refused ->
        evalType env{envDepth = envDepth env + 1} elseTy
  MapFieldsTypeExpr keyVar target mFilter valueTy -> do
    targetExp <- evalOpened env target
    case targetExp of
      ExpRecord _ fs -> do
        kept <- case mFilter of
          Nothing -> pure fs
          Just flt -> filterM (fieldMatchesFilter env keyVar target flt) fs
        mapped <- mapM (mapOneField env keyVar target valueTy) kept
        pure (ExpRecord sp mapped)
      _ -> do
        reportErr "E1070" sp "field comprehension requires a record type" Nothing
        pure (ExpSyntax (Located sp InvalidType))
  KeySetTypeExpr keys ->
    pure (ExpSyntax (Located sp (TemplateType (KeySetTypeExpr keys))))
  TypeOfExpr (Located vsp varName) -> case Map.lookup varName (envValues env) of
    Just syn -> evalType env syn
    Nothing -> do
      reportErr "E1071" vsp ("`typeof` cannot resolve `" <> varName <> "` at compile time")
        (Just "use `typeof` on a top-level annotated binding or function")
      pure (ExpSyntax (Located sp InvalidType))
  MergeTypeExpr leftTy rightTy -> do
    lExp <- evalOpened env leftTy
    rExp <- evalOpened env rightTy
    applyMergeRecords sp lExp rExp
  _ -> pure (ExpSyntax (Located sp (TemplateType expr)))

mapOneField
  :: EvalEnv
  -> Located Text
  -> Located TypeSyntax
  -> Located TypeSyntax
  -> Located FieldDeclaration
  -> Eval (Located FieldDeclaration)
mapOneField env (Located _ keyVar) target valueTy (Located fsp fd) = do
  held <- withFieldType env keyVar (fieldType fd)
  newTy <- evalToSyntax held{envDepth = envDepth env + 1} (substituteFieldLookup keyVar target valueTy)
  pure (Located fsp fd{fieldType = newTy})

{-| Evaluate a `when` filter clause on one field of a record comprehension. -}
fieldMatchesFilter
  :: EvalEnv
  -> Located Text
  -> Located TypeSyntax
  -> TemplateFieldFilter
  -> Located FieldDeclaration
  -> Eval Bool
fieldMatchesFilter env (Located _ keyVar) target flt (Located _ fd) = case flt of
  FilterMutable wantMut _ -> pure (fieldMutable fd == wantMut)
  FilterExtends wantPos subjTy patTy -> do
    held <- withFieldType env keyVar (fieldType fd)
    subjExp <- evalOpened held{envDepth = envDepth env + 1} (substituteFieldLookup keyVar target subjTy)
    answer <- answerPattern env (locatedSpan patTy) (\e -> matchTypePat e patTy subjExp Map.empty)
    pure $ case answer of
      Matched _ -> wantPos
      Refused -> not wantPos
      Undecided -> False

{-| Hold the current field's type for the clauses of a comprehension. The type
    was written where the record was, so it is read without the template's own
    names: a field typed by a caller's `T` is not the template's `T`. -}
withFieldType :: EvalEnv -> Text -> Located TypeSyntax -> Eval EvalEnv
withFieldType env keyVar fieldSyntax = do
  settled <- evalToSyntax env{envBindings = Map.empty, envArgSyntax = Map.empty} fieldSyntax
  pure env{envBindings = Map.insert (fieldTypeName keyVar) (ExpSyntax settled) (envBindings env)}

{-| The name `T[K]` is held under, which no source can write. It carries the
    key, so a comprehension inside another keeps both field types. -}
fieldTypeName :: Text -> Text
fieldTypeName keyVar = "[" <> keyVar <> "]"

{-| Replace `T[K]` (parsed as `NamedType T [NamedType K []]`) with the name of
    the current field's type inside `{ for K in keyof T => K: Option[T[K]] }`. -}
substituteFieldLookup :: Text -> Located TypeSyntax -> Located TypeSyntax -> Located TypeSyntax
substituteFieldLookup keyVar target (Located sp syn) = case syn of
  NamedType path [Located _ (NamedType argPath [])]
    | moduleNameText argPath == keyVar, matchesTarget path target ->
        Located sp (NamedType (ModuleName (fieldTypeName keyVar :| [])) [])
  NamedType path args ->
    Located sp (NamedType path (map (substituteFieldLookup keyVar target) args))
  ReferenceType m inner ->
    Located sp (ReferenceType m (substituteFieldLookup keyVar target inner))
  TupleType ts ->
    Located sp (TupleType (map (substituteFieldLookup keyVar target) ts))
  FunctionType a ps r ->
    Located sp (FunctionType a (map go ps) (go r))
  TemplateType expr -> Located sp (TemplateType (inTemplate expr))
  _ -> Located sp syn
 where
  go = substituteFieldLookup keyVar target
  goField (Located fsp fd) = Located fsp fd{fieldType = go (fieldType fd)}
  inTemplate expr = case expr of
    ConditionalTypeExpr subj pat thenTy elseTy -> ConditionalTypeExpr (go subj) (go pat) (go thenTy) (go elseTy)
    MergeTypeExpr l r -> MergeTypeExpr (go l) (go r)
    WithoutTypeExpr t ks -> WithoutTypeExpr (go t) ks
    OnlyTypeExpr t ks -> OnlyTypeExpr (go t) ks
    RecordShapeExpr fs -> RecordShapeExpr (map goField fs)
    InferTypeExpr v bound -> InferTypeExpr v (go <$> bound)
    SpreadTypeExpr t -> SpreadTypeExpr (go t)
    -- An inner comprehension over the same key name binds its own `K`.
    MapFieldsTypeExpr k t flt v
      | locatedValue k == keyVar -> MapFieldsTypeExpr k (go t) flt v
      | otherwise -> MapFieldsTypeExpr k (go t) flt (go v)
    _ -> expr
  matchesTarget path (Located _ (NamedType tPath [])) = moduleNameText path == moduleNameText tPath
  matchesTarget _ _ = True

resolveKeys :: EvalEnv -> Span -> TemplateKeyTarget -> Eval [Located Text]
resolveKeys env _ keyTarget = case keyTarget of
  KeyListTarget ks -> pure ks
  KeyParamTarget (Located ksp paramName) -> case Map.lookup paramName (envBindings env) of
    Just (ExpSyntax (Located _ (TemplateType (KeySetTypeExpr ks)))) -> pure ks
    _ -> do
      reportErr "E1071" ksp ("`" <> paramName <> "` is not bound to a key set")
        (Just "pass a key set like `#{password}` as the template argument")
      pure []

applyKeyFilter :: Bool -> Span -> Expanded -> [Located Text] -> Eval Expanded
applyKeyFilter keepMatching sp base keys = case base of
  ExpRecord _ fs -> do
    let validNames = Set.fromList [locatedValue (fieldName (locatedValue f)) | f <- fs]
        keySet = Set.fromList (map locatedValue keys)
    mapM_ (validateKey validNames) keys
    let filtered =
          [ f
          | f <- fs
          , let present = Set.member (locatedValue (fieldName (locatedValue f))) keySet
          , present == keepMatching
          ]
    pure (ExpRecord sp filtered)
  ExpSum _ vs -> do
    let validNames = Set.fromList [locatedValue (variantName (locatedValue v)) | v <- vs]
        keySet = Set.fromList (map locatedValue keys)
    mapM_ (validateVariant validNames) keys
    let filtered =
          [ v
          | v <- vs
          , let present = Set.member (locatedValue (variantName (locatedValue v))) keySet
          , present == keepMatching
          ]
    pure (ExpSum sp filtered)
  _ -> do
    reportErr "E1071" sp "`only` and `without` require a record or sum type" Nothing
    pure (ExpSyntax (Located sp InvalidType))
 where
  validateKey valid (Located ksp k)
    | Set.member k valid = pure ()
    | otherwise =
        reportErr "E1071" ksp ("unknown field `" <> k <> "` in record type")
          (Just "check the field name against the record's declared fields")
  validateVariant valid (Located ksp k)
    | Set.member k valid = pure ()
    | otherwise =
        reportErr "E1071" ksp ("unknown variant `" <> k <> "` in sum type")
          (Just "check the variant name against the sum type's declared variants")

evalExtTypeDecl :: EvalEnv -> Span -> TypeDeclarationValue -> [Located TypeSyntax] -> Eval Expanded
evalExtTypeDecl env sp td args = do
  let tparams = typeTypeParams td
  evaledArgs <- mapM (evalType env) args
  if length tparams /= length evaledArgs
    then do
      reportErr "E1072" sp
        ("type `" <> locatedValue (typeName td) <> "` expects " <> Text.pack (show (length tparams)) <> " type argument(s)")
        Nothing
      pure (ExpSyntax (Located sp InvalidType))
    else do
      boundRes <- checkExtTypeParams env sp (zip tparams evaledArgs) Map.empty
      case boundRes of
        Nothing -> pure (ExpSyntax (Located sp InvalidType))
        Just _ -> do
          rawArgSyntaxes <- mapM (evalToSyntax env) args
          let synBindings = Map.fromList [(locatedValue (typeParamName tp), ExpSyntax argSyn) | (Located _ tp, argSyn) <- zip tparams rawArgSyntaxes]
              env' = env{envBindings = Map.union synBindings (envBindings env), envDepth = envDepth env + 1}
          case locatedValue (typeDefinition td) of
            RecordDefinition fs -> ExpRecord sp <$> mapM (expandFieldDecl env') fs
            SumDefinition vs -> ExpSum sp <$> mapM (expandVariant env') vs
            AliasDefinition syn -> evalType env' syn
            ExtendedRecordDefinition base extra -> do
              baseExp <- evalType env' base
              extra' <- mapM (expandFieldDecl env') extra
              case baseExp of
                ExpRecord _ bfs -> ExpRecord sp <$> mergeRecordFields sp bfs extra'
                _ -> pure (ExpSyntax (Located sp InvalidType))
            RefinedDefinition baseTy _ -> do
              baseSyn <- evalToSyntax env' baseTy
              pure (ExpRecord sp [Located sp (FieldDeclaration False [] (Located sp "value") baseSyn)])
            InvalidDefinition -> pure (ExpSyntax (Located sp InvalidType))

evalUserTemplate :: EvalEnv -> Span -> Template -> [Located TypeSyntax] -> Eval Expanded
evalUserTemplate env sp tmpl args = do
  let params = templateParams tmpl
      tmplName = locatedValue (templateName tmpl)
  if length args > length params
    then do
      reportErr "E1072" sp
        ("template `" <> tmplName <> "` expects at most " <> Text.pack (show (length params)) <> " argument(s)")
        Nothing
      pure (ExpSyntax (Located sp InvalidType))
    else do
      resolved <- resolveTemplateArgs env sp tmplName params args Map.empty Map.empty [] []
      case resolved of
        Nothing -> pure (ExpSyntax (Located sp InvalidType))
        Just (evaledArgs, argSyntaxes) -> do
          let memoKey = (tmplName, map (Text.pack . show . locatedValue . keySyntax) evaledArgs)
              keySyntax argument = case argument of
                ExpSyntax carried -> carried
                _ -> expandedToSyntax sp argument
          cached <- lookupMemo memoKey
          case cached of
            Just hit -> pure hit
            Nothing -> do
              boundRes <- checkTemplateParams env sp (zip params evaledArgs) Map.empty
              case boundRes of
                Nothing -> pure (ExpSyntax (Located sp InvalidType))
                Just bindings -> do
                  let synMap = Map.fromList [(locatedValue (templateParamName tp), s) | (Located _ tp, s) <- zip params argSyntaxes]
                      env' = env{envBindings = bindings, envArgSyntax = Map.union synMap (envArgSyntax env), envDepth = envDepth env + 1}
                  result <- evalTemplateBody env' (templateBody tmpl)
                  insertMemo memoKey result
                  pure result

resolveTemplateArgs
  :: EvalEnv
  -> Span
  -> Text
  -> [Located TemplateParam]
  -> [Located TypeSyntax]
  -> Map Text Expanded
  -> Map Text (Located TypeSyntax)
  -> [Expanded]
  -> [Located TypeSyntax]
  -> Eval (Maybe ([Expanded], [Located TypeSyntax]))
resolveTemplateArgs _ _ _ [] _ _ _ evalAcc synAcc =
  pure (Just (reverse evalAcc, reverse synAcc))
resolveTemplateArgs env sp tmplName (Located _ tp : ps) (a : as) bindAcc synAcc evalAcc synAccList = do
  let pname = locatedValue (templateParamName tp)
  ev <- evalType env a
  sy <- evalToSyntax env a
  resolveTemplateArgs env sp tmplName ps as
    (Map.insert pname ev bindAcc)
    (Map.insert pname sy synAcc)
    (ev : evalAcc)
    (sy : synAccList)
resolveTemplateArgs env sp tmplName (Located _ tp : ps) [] bindAcc synAcc evalAcc synAccList =
  case templateParamDefault tp of
    Just defTy -> do
      let pname = locatedValue (templateParamName tp)
          stepEnv = env{envBindings = Map.union bindAcc (envBindings env), envArgSyntax = Map.union synAcc (envArgSyntax env)}
      ev <- evalType stepEnv defTy
      sy <- evalToSyntax stepEnv defTy
      resolveTemplateArgs env sp tmplName ps []
        (Map.insert pname ev bindAcc)
        (Map.insert pname sy synAcc)
        (ev : evalAcc)
        (sy : synAccList)
    Nothing -> do
      reportErr "E1072" sp
        ("template `" <> tmplName <> "` is missing required argument for `" <> locatedValue (templateParamName tp) <> "`")
        Nothing
      pure Nothing

checkTemplateParams
  :: EvalEnv
  -> Span
  -> [(Located TemplateParam, Expanded)]
  -> Map Text Expanded
  -> Eval (Maybe (Map Text Expanded))
checkTemplateParams _ _ [] acc = pure (Just acc)
checkTemplateParams env callSpan ((Located _ tp, arg) : rest) acc = do
  let pname = locatedValue (templateParamName tp)
      accWithParam = Map.insert pname arg acc
  case templateParamExtends tp of
    Nothing -> checkTemplateParams env callSpan rest accWithParam
    Just boundPat ->
      case matchTypePat env{envBindings = accWithParam} boundPat arg accWithParam of
        Just matched -> checkTemplateParams env callSpan rest matched
        Nothing -> do
          reportErr "E1072" callSpan
            ("template argument for `" <> pname <> "` does not satisfy its `extends` bound")
            (Just "ensure the record has all required fields with matching mutability and types")
          pure Nothing

evalTemplateBody :: EvalEnv -> Located TemplateBody -> Eval Expanded
evalTemplateBody env (Located sp body) = case body of
  TemplateTypeBody syn -> evalType env syn
  TemplateMatchBody subj arms -> do
    subjExp <- evalType env subj
    opened <- openExpanded env subjExp
    matchArms env sp subjExp opened arms

{-| The first arm that takes the type. A type already reported as invalid takes
    no arm and is not reported again. -}
matchArms :: EvalEnv -> Span -> Expanded -> Expanded -> [Located TemplateMatchArm] -> Eval Expanded
matchArms _ sp (ExpSyntax (Located _ InvalidType)) _ _ = pure (ExpSyntax (Located sp InvalidType))
matchArms _ sp _ _ [] = do
  reportErr "E1079" sp "no arm of this template match takes the type it was given"
    (Just "add `case _ => ...` for the types the other arms leave")
  pure (ExpSyntax (Located sp InvalidType))
matchArms env sp subj opened (Located _ arm : rest) = do
  answer <- answerPattern env (locatedSpan (templateArmPattern arm)) $ \asked ->
    matchTemplateArm asked (locatedValue (templateArmPattern arm)) subj opened
  case answer of
    Undecided -> pure (ExpSyntax (Located sp InvalidType))
    Matched bindings -> evalArmBody bindings arm
    Refused -> matchArms env sp subj opened rest
 where
  evalArmBody bindings taken =
    evalType env
      { envBindings = Map.union bindings (envBindings env)
      , envArgSyntax = Map.withoutKeys (envArgSyntax env) (Map.keysSet bindings)
      , envDepth = envDepth env + 1
      }
      (templateArmBody taken)

{-| What an arm names when it takes a type. A declared record or sum is matched
    by its definition and bound under its own name. -}
matchTemplateArm :: EvalEnv -> TemplatePattern -> Expanded -> Expanded -> Maybe (Map Text Expanded)
matchTemplateArm env pat subj opened = case (pat, opened) of
  (TemplateWildPat (Located _ b), _) -> Just (Map.singleton b subj)
  (TemplateRecordPat (Located _ b), ExpRecord _ _) -> Just (Map.singleton b subj)
  (TemplateSumPat (Located _ b), ExpSum _ _) -> Just (Map.singleton b subj)
  (TemplateOptionPat (Located _ b), ExpSyntax (Located _ (NamedType path [inner])))
    | moduleNameText path == "Option" -> Just (Map.singleton b (ExpSyntax inner))
  (TemplateArrayPat (Located _ b), ExpSyntax (Located _ (NamedType path [elemTy])))
    | moduleNameText path == "Array" -> Just (Map.singleton b (ExpSyntax elemTy))
  (TemplateFnPat params result, ExpSyntax (Located at (FunctionType False ps ret))) ->
    Just (functionParts at params ps result ret)
  (TemplateAsyncFnPat params result, ExpSyntax (Located at (FunctionType True ps ret))) ->
    Just (functionParts at params ps result ret)
  _ | answersAll env subj -> Just Map.empty
  _ -> Nothing
 where
  functionParts at (Located _ params) ps (Located _ result) ret =
    Map.fromList [(params, ExpSyntax (packed at ps)), (result, ExpSyntax ret)]

{-| Built-in standard templates: `Partial`, `WrapOption`, `DeepOptional`,
    `DeepRequired`, `OmitNever`, `DeepOmit`, `DeepPick`, `ReturnType`, `Params`. -}
evalBuiltinTemplate :: EvalEnv -> Span -> Text -> [Located TypeSyntax] -> Eval Expanded
evalBuiltinTemplate env sp name args = case (name, args) of
  ("WrapOption", [arg]) -> do
    t <- evalToSyntax env arg
    pure (ExpSyntax (wrapOptionSyntax sp t))
  ("Partial", [arg]) -> do
    expanded <- evalOpened env arg
    pure (applyPartial sp expanded)
  ("DeepOptional", [arg]) -> do
    expanded <- evalOpened env arg
    applyDeepOptional env (deepSeed arg) sp expanded
  ("DeepRequired", [arg]) -> do
    expanded <- evalOpened env arg
    applyDeepRequired env (deepSeed arg) sp expanded
  ("MakeOptional", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractLocatedKeySet env sp keyArg
    applyMakeOptional sp expanded keys
  ("MakeRequired", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractLocatedKeySet env sp keyArg
    applyMakeRequired sp expanded keys
  ("Readonly", [arg]) -> do
    expanded <- evalOpened env arg
    pure (applyMutability False expanded)
  ("Mutable", [arg]) -> do
    expanded <- evalOpened env arg
    pure (applyMutability True expanded)
  ("DeepReadonly", [arg]) -> do
    expanded <- evalOpened env arg
    applyDeepMutability env (deepSeed arg) sp False expanded
  ("DeepMutable", [arg]) -> do
    expanded <- evalOpened env arg
    applyDeepMutability env (deepSeed arg) sp True expanded
  ("SetReadonly", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractLocatedKeySet env sp keyArg
    applySetMutability sp False expanded keys
  ("SetMutable", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractLocatedKeySet env sp keyArg
    applySetMutability sp True expanded keys
  ("FieldOf", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractLocatedKeySet env sp keyArg
    applyFieldOf sp expanded keys
  ("Merge", [a, b]) -> do
    lExp <- evalOpened env a
    rExp <- evalOpened env b
    applyMergeRecords sp lExp rExp
  ("OmitNever", [arg]) -> do
    expanded <- evalOpened env arg
    pure (applyOmitNever sp expanded)
  ("DeepOmit", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractKeySet env sp keyArg
    applyDeepOmit env sp (Set.fromList keys) expanded
  ("DeepPick", [arg, keyArg]) -> do
    expanded <- evalOpened env arg
    keys <- extractKeySet env sp keyArg
    applyDeepPick env sp (Set.fromList keys) expanded
  ("ReturnType", [arg]) -> do
    expanded <- evalOpened env arg
    applyReturnType sp expanded
  ("Params", [arg]) -> do
    expanded <- evalOpened env arg
    applyParams sp expanded
  ("SyncFn", [arg]) -> do
    expanded <- evalOpened env arg
    applySyncFn sp expanded
  ("AsyncFn", [arg]) -> do
    expanded <- evalOpened env arg
    applyAsyncFn sp expanded
  ("PureFn", [arg]) -> do
    expanded <- evalOpened env arg
    applyPureFn sp expanded
  ("RouteParams", [arg]) -> do
    expanded <- evalOpened env arg
    applyRouteParams sp expanded
  ("PrefixKeys", [recArg, litArg]) -> do
    recExp <- evalOpened env recArg
    litExp <- evalType env litArg
    applyRenameKeys sp "PrefixKeys" (\p k -> p <> k) recExp litExp
  ("SuffixKeys", [recArg, litArg]) -> do
    recExp <- evalOpened env recArg
    litExp <- evalType env litArg
    applyRenameKeys sp "SuffixKeys" (\s k -> k <> s) recExp litExp
  ("SnakeKeys", [recArg]) -> do
    recExp <- evalOpened env recArg
    applyKeyTransform sp "SnakeKeys" camelToSnake recExp
  ("CamelKeys", [recArg]) -> do
    recExp <- evalOpened env recArg
    applyKeyTransform sp "CamelKeys" snakeToCamel recExp
  ("QueryParams", [arg]) -> do
    expanded <- evalOpened env arg
    applyQueryParams sp expanded
  ("TupleConcat", [a, b]) -> do
    aExp <- evalType env a
    bExp <- evalType env b
    pure (buildTupleExp sp (tupleElementsOf aExp <> tupleElementsOf bExp))
  ("TuplePush", [t, x]) -> do
    tExp <- evalType env t
    xSyn <- evalToSyntax env x
    pure (buildTupleExp sp (tupleElementsOf tExp <> [xSyn]))
  ("TupleUnshift", [x, t]) -> do
    xSyn <- evalToSyntax env x
    tExp <- evalType env t
    pure (buildTupleExp sp (xSyn : tupleElementsOf tExp))
  ("TupleReverse", [t]) -> do
    tExp <- evalType env t
    pure (buildTupleExp sp (reverse (tupleElementsOf tExp)))
  ("TupleHead", [t]) -> do
    tExp <- evalType env t
    pure $ case tupleElementsOf tExp of
      hd : _ -> ExpSyntax hd
      [] -> ExpSyntax (Located sp (NamedType (ModuleName ("Never" :| [])) []))
  ("TupleTail", [t]) -> do
    tExp <- evalType env t
    pure $ case tupleElementsOf tExp of
      _ : tl -> buildTupleExp sp tl
      [] -> ExpSyntax (Located sp UnitType)
  ("TupleInit", [t]) -> do
    tExp <- evalType env t
    let elems = tupleElementsOf tExp
    pure $ if null elems then ExpSyntax (Located sp UnitType) else buildTupleExp sp (init elems)
  ("TupleLast", [t]) -> do
    tExp <- evalType env t
    let elems = tupleElementsOf tExp
    pure $ if null elems then ExpSyntax (Located sp (NamedType (ModuleName ("Never" :| [])) [])) else ExpSyntax (last elems)
  ("TupleZip", [a, b]) -> do
    aExp <- evalType env a
    bExp <- evalType env b
    let pairs = [Located sp (TupleType [x, y]) | (x, y) <- zip (tupleElementsOf aExp) (tupleElementsOf bExp)]
    pure (buildTupleExp sp pairs)
  ("Packed", [arg]) -> do
    expanded <- evalType env arg
    applyPacked sp expanded
  ("VariantPayload", [sumArg, keyArg]) -> do
    sumExp <- evalType env sumArg
    keys <- extractLocatedKeySet env sp keyArg
    applyVariantPayload sp sumExp keys
  _ -> do
    reportErr "E1072" sp ("wrong number of arguments to template `" <> name <> "`") Nothing
    pure (ExpSyntax (Located sp InvalidType))

extractKeySet :: EvalEnv -> Span -> Located TypeSyntax -> Eval [Text]
extractKeySet env sp arg = map locatedValue <$> extractLocatedKeySet env sp arg

extractLocatedKeySet :: EvalEnv -> Span -> Located TypeSyntax -> Eval [Located Text]
extractLocatedKeySet env sp arg = do
  expanded <- evalType env arg
  case expanded of
    ExpSyntax (Located _ (TemplateType (KeySetTypeExpr ks))) -> pure ks
    _ -> do
      reportErr "E1071" sp "expected a key set such as `#{password}`" Nothing
      pure []

unwrapOptionSyntax :: Located TypeSyntax -> Located TypeSyntax
unwrapOptionSyntax loc@(Located _ syn) = case syn of
  NamedType path [inner] | moduleNameText path == "Option" -> inner
  _ -> loc

applyMakeOptional :: Span -> Expanded -> [Located Text] -> Eval Expanded
applyMakeOptional sp base keys = case base of
  ExpRecord rSp fs -> do
    let validNames = Set.fromList [locatedValue (fieldName (locatedValue f)) | f <- fs]
        keySet = Set.fromList (map locatedValue keys)
    mapM_ (validateMakeKey validNames) keys
    let updated =
          [ if Set.member (locatedValue (fieldName fd)) keySet
              then Located fsp fd{fieldType = wrapOptionSyntax fsp (fieldType fd)}
              else f
          | f@(Located fsp fd) <- fs
          ]
    pure (ExpRecord rSp updated)
  _ -> do
    reportErr "E1071" sp "`MakeOptional` requires a record type" Nothing
    pure (ExpSyntax (Located sp InvalidType))

applyMakeRequired :: Span -> Expanded -> [Located Text] -> Eval Expanded
applyMakeRequired sp base keys = case base of
  ExpRecord rSp fs -> do
    let validNames = Set.fromList [locatedValue (fieldName (locatedValue f)) | f <- fs]
        keySet = Set.fromList (map locatedValue keys)
    mapM_ (validateMakeKey validNames) keys
    let updated =
          [ if Set.member (locatedValue (fieldName fd)) keySet
              then Located fsp fd{fieldType = unwrapOptionSyntax (fieldType fd)}
              else f
          | f@(Located fsp fd) <- fs
          ]
    pure (ExpRecord rSp updated)
  _ -> do
    reportErr "E1071" sp "`MakeRequired` requires a record type" Nothing
    pure (ExpSyntax (Located sp InvalidType))

validateMakeKey :: Set Text -> Located Text -> Eval ()
validateMakeKey valid (Located ksp k)
  | Set.member k valid = pure ()
  | otherwise =
      reportErr "E1071" ksp ("unknown field `" <> k <> "` in record type")
        (Just "check the field name against the record's declared fields")

applyMutability :: Bool -> Expanded -> Expanded
applyMutability isMut expanded = case expanded of
  ExpRecord rSp fs -> ExpRecord rSp [Located fsp fd{fieldMutable = isMut} | Located fsp fd <- fs]
  other -> other

applySetMutability :: Span -> Bool -> Expanded -> [Located Text] -> Eval Expanded
applySetMutability sp isMut base keys = case base of
  ExpRecord rSp fs -> do
    let validNames = Set.fromList [locatedValue (fieldName (locatedValue f)) | f <- fs]
        keySet = Set.fromList (map locatedValue keys)
    mapM_ (validateMakeKey validNames) keys
    let updated =
          [ if Set.member (locatedValue (fieldName fd)) keySet
              then Located fsp fd{fieldMutable = isMut}
              else f
          | f@(Located fsp fd) <- fs
          ]
    pure (ExpRecord rSp updated)
  _ -> do
    reportErr "E1071" sp "`SetReadonly` and `SetMutable` require a record type" Nothing
    pure (ExpSyntax (Located sp InvalidType))

applyDeepMutability :: EvalEnv -> Set Text -> Span -> Bool -> Expanded -> Eval Expanded
applyDeepMutability env seen _ isMut expanded
  | envDepth env > maxTemplateDepth = pure expanded
  | otherwise = case expanded of
      ExpRecord rSp fs -> do
        fs' <- mapM deepMutField fs
        pure (ExpRecord rSp fs')
      other -> pure other
 where
  env' = env{envDepth = envDepth env + 1}
  deepMutField (Located fsp fd) = do
    ty' <- deepMutType seen (fieldType fd)
    pure (Located fsp fd{fieldMutable = isMut, fieldType = ty'})
  -- Records are reached through fields, tuples, `Array[...]` and `Option[...]`; a
  -- record already entered keeps its name, and an unchanged one keeps its type.
  deepMutType inner ty@(Located tsp syn) = case deepEnter inner ty of
    Nothing -> pure ty
    Just next -> case syn of
      NamedType path [elemTy]
        | moduleNameText path `elem` ["Array", "Option"] -> do
            elemTy' <- deepMutType next elemTy
            pure (if agreeSyntax env elemTy' elemTy then ty else Located tsp (NamedType path [elemTy']))
      TupleType ts -> do
        ts' <- mapM (deepMutType next) ts
        pure (if and (zipWith (agreeSyntax env) ts' ts) then ty else Located tsp (TupleType ts'))
      _ -> do
        tyExp <- evalType env' ty
        case tyExp of
          ExpRecord _ _ -> do
            sub <- applyDeepMutability env' next tsp isMut tyExp
            if agree env sub tyExp then pure ty else expandedToSyntaxM tsp sub
          _ -> pure ty

applyFieldOf :: Span -> Expanded -> [Located Text] -> Eval Expanded
applyFieldOf sp base keys = case (base, keys) of
  (ExpRecord _ fs, [Located ksp k]) ->
    case [fieldType fd | Located _ fd <- fs, locatedValue (fieldName fd) == k] of
      ft : _ -> pure (ExpSyntax ft)
      [] -> do
        reportErr "E1071" ksp ("unknown field `" <> k <> "` in record type")
          (Just "check the field name against the record's declared fields")
        pure (ExpSyntax (Located sp InvalidType))
  _ -> do
    reportErr "E1071" sp "`FieldOf` requires a record type and a single key `#{field}`" Nothing
    pure (ExpSyntax (Located sp InvalidType))

applyMergeRecords :: Span -> Expanded -> Expanded -> Eval Expanded
applyMergeRecords sp lExp rExp = case (lExp, rExp) of
  (ExpRecord _ lfs, ExpRecord _ rfs) -> ExpRecord sp <$> mergeRecordFields sp lfs rfs
  _ -> do
    reportErr "E1070" sp "record intersection `&` / `Merge` requires two record types" Nothing
    pure (ExpSyntax (Located sp InvalidType))

wrapOptionSyntax :: Span -> Located TypeSyntax -> Located TypeSyntax
wrapOptionSyntax sp loc@(Located _ syn) = case syn of
  NamedType path [_] | moduleNameText path == "Option" -> loc
  _ -> Located sp (NamedType (ModuleName ("Option" :| [])) [loc])

applyPartial :: Span -> Expanded -> Expanded
applyPartial _ expanded = case expanded of
  ExpRecord rSp fs -> ExpRecord rSp (map wrapField fs)
  ExpSum sSp vs -> ExpSum sSp (map wrapVariant vs)
  other -> other
 where
  wrapField (Located fsp fd) = Located fsp fd{fieldType = wrapOptionSyntax fsp (fieldType fd)}
  wrapVariant (Located vsp v) = case variantPayload v of
    RecordPayload fs -> Located vsp v{variantPayload = RecordPayload (map wrapField fs)}
    _ -> Located vsp v

{-| The named records a deep template is already inside. A reference to one
    of them closes a cycle (`type Menu = { kids: Array[Menu] }`) and is left
    as written instead of being expanded again. -}
deepSeed :: Located TypeSyntax -> Set Text
deepSeed syn = fromMaybe Set.empty (deepEnter Set.empty syn)

{-| The names to carry into `syn`, or nothing when `syn` names a record the
    walk is already inside. -}
deepEnter :: Set Text -> Located TypeSyntax -> Maybe (Set Text)
deepEnter seen (Located _ syn) = case syn of
  NamedType path []
    | Set.member name seen -> Nothing
    | otherwise -> Just (Set.insert name seen)
   where
    name = moduleNameText path
  _ -> Just seen

-- | Applies a deep template to each tuple element; an element naming a record
-- already entered keeps its name.
deepTupleElems
  :: EvalEnv -> Set Text -> (Set Text -> Span -> Expanded -> Eval Expanded)
  -> [Located TypeSyntax] -> Eval [Located TypeSyntax]
deepTupleElems env seen apply = mapM step
 where
  step t@(Located tsp _) = case deepEnter seen t of
    Nothing -> pure t
    Just next -> evalType env t >>= apply next tsp >>= expandedToSyntaxM tsp

applyDeepOptional :: EvalEnv -> Set Text -> Span -> Expanded -> Eval Expanded
applyDeepOptional env seen _ expanded = case expanded of
  ExpRecord rSp fs -> do
    fs' <- mapM deepOptField fs
    pure (ExpRecord rSp fs')
  ExpSum sSp vs -> do
    vs' <- mapM deepOptVariant vs
    pure (ExpSum sSp vs')
  ExpSyntax (Located asp (NamedType path [elemTy]))
    | moduleNameText path `elem` ["Array", "Option"]
    , Just inner <- deepEnter seen elemTy -> do
        elemExp <- evalType env elemTy
        elemOpt <- applyDeepOptional env inner asp elemExp
        elemSyn <- expandedToSyntaxM asp elemOpt
        pure (ExpSyntax (Located asp (NamedType path [elemSyn])))
  ExpSyntax (Located tsp (TupleType ts)) ->
    ExpSyntax . Located tsp . TupleType <$> deepTupleElems env seen (applyDeepOptional env) ts
  other -> pure other
 where
  -- A field reaches records through its own record type and through tuple,
  -- `Array[...]` and `Option[...]` elements alike, as a whole argument does above.
  deepOptField (Located fsp fd) = case deepEnter seen (fieldType fd) of
    Nothing -> pure (Located fsp fd{fieldType = wrapOptionSyntax fsp (fieldType fd)})
    Just inner -> do
      ftExp <- evalType env (fieldType fd)
      sub <- applyDeepOptional env inner fsp ftExp
      subSyn <- expandedToSyntaxM fsp sub
      pure (Located fsp fd{fieldType = wrapOptionSyntax fsp subSyn})
  deepOptVariant (Located vsp v) = case variantPayload v of
    RecordPayload fs -> do
      fs' <- mapM deepOptField fs
      pure (Located vsp v{variantPayload = RecordPayload fs'})
    _ -> pure (Located vsp v)

applyDeepRequired :: EvalEnv -> Set Text -> Span -> Expanded -> Eval Expanded
applyDeepRequired env seen sp expanded = case expanded of
  ExpSyntax (Located osp (NamedType path [inner]))
    | moduleNameText path == "Option" -> case deepEnter seen inner of
        Nothing -> pure (ExpSyntax inner{locatedSpan = osp})
        Just next -> evalType env inner >>= applyDeepRequired env next sp
  ExpSyntax (Located asp (NamedType path [elemTy]))
    | moduleNameText path == "Array"
    , Just inner <- deepEnter seen elemTy -> do
        elemExp <- evalType env elemTy
        elemReq <- applyDeepRequired env inner asp elemExp
        elemSyn <- expandedToSyntaxM asp elemReq
        pure (ExpSyntax (Located asp (NamedType path [elemSyn])))
  ExpSyntax (Located tsp (TupleType ts)) ->
    ExpSyntax . Located tsp . TupleType <$> deepTupleElems env seen (applyDeepRequired env) ts
  ExpRecord rSp fs -> do
    fs' <- mapM deepReqField fs
    pure (ExpRecord rSp fs')
  ExpSum sSp vs -> do
    vs' <- mapM deepReqVariant vs
    pure (ExpSum sSp vs')
  other -> pure other
 where
  deepReqField (Located fsp fd) = case deepEnter seen (fieldType fd) of
    Nothing -> pure (Located fsp fd)
    Just inner -> do
      ftExp <- evalType env (fieldType fd)
      sub <- applyDeepRequired env inner fsp ftExp
      subSyn <- expandedToSyntaxM fsp sub
      pure (Located fsp fd{fieldType = subSyn})
  deepReqVariant (Located vsp v) = case variantPayload v of
    RecordPayload fs -> do
      fs' <- mapM deepReqField fs
      pure (Located vsp v{variantPayload = RecordPayload fs'})
    _ -> pure (Located vsp v)

applyOmitNever :: Span -> Expanded -> Expanded
applyOmitNever _ expanded = case expanded of
  ExpRecord rSp fs ->
    ExpRecord rSp [f | f <- fs, not (isNeverSyntax (fieldType (locatedValue f)))]
  other -> other
 where
  isNeverSyntax (Located _ (NamedType path [])) = moduleNameText path == "Never"
  isNeverSyntax _ = False

applyDeepOmit :: EvalEnv -> Span -> Set Text -> Expanded -> Eval Expanded
applyDeepOmit env _ keys expanded = case expanded of
  ExpRecord rSp fs -> do
    let kept = [f | f <- fs, not (Set.member (locatedValue (fieldName (locatedValue f))) keys)]
    fs' <- mapM recurseField kept
    pure (ExpRecord rSp fs')
  other -> pure other
 where
  recurseField (Located fsp fd) = do
    ftExp <- evalType env (fieldType fd)
    case ftExp of
      ExpRecord _ _ -> do
        sub <- applyDeepOmit env fsp keys ftExp
        if agree env sub ftExp
          then pure (Located fsp fd)
          else do
            subSyn <- expandedToSyntaxM fsp sub
            pure (Located fsp fd{fieldType = subSyn})
      _ -> pure (Located fsp fd)

applyDeepPick :: EvalEnv -> Span -> Set Text -> Expanded -> Eval Expanded
applyDeepPick env _ keys expanded = case expanded of
  ExpRecord rSp fs -> do
    picked <- foldM pickOne [] fs
    pure (ExpRecord rSp (reverse picked))
  other -> pure other
 where
  pickOne acc f@(Located fsp fd)
    | Set.member (locatedValue (fieldName fd)) keys = pure (f : acc)
    | otherwise = do
        ftExp <- evalType env (fieldType fd)
        case ftExp of
          ExpRecord _ _ -> do
            sub <- applyDeepPick env fsp keys ftExp
            case sub of
              ExpRecord _ [] -> pure acc
              _
                | agree env sub ftExp -> pure (Located fsp fd : acc)
                | otherwise -> do
                    subSyn <- expandedToSyntaxM fsp sub
                    pure (Located fsp fd{fieldType = subSyn} : acc)
          _ -> pure acc

applyReturnType :: Span -> Expanded -> Eval Expanded
applyReturnType sp expanded = case expanded of
  ExpSyntax (Located _ (UnsafeType _ inner)) ->
    applyReturnType sp (ExpSyntax inner)
  ExpSyntax (Located _ (FunctionType False _ ret)) ->
    pure (ExpSyntax ret)
  ExpSyntax (Located _ (FunctionType True _ ret)) ->
    pure (ExpSyntax (Located sp (NamedType (ModuleName ("Task" :| [])) [ret])))
  _ -> do
    reportErr "E1073" sp "`ReturnType` expects a function type"
      (Just "pass a function type such as `fn(Int) -> Str` or `async fn(Int) -> Str`")
    pure (ExpSyntax (Located sp InvalidType))

applyParams :: Span -> Expanded -> Eval Expanded
applyParams sp expanded = case expanded of
  ExpSyntax (Located _ (UnsafeType _ inner)) ->
    applyParams sp (ExpSyntax inner)
  ExpSyntax (Located _ (FunctionType _ [] _)) ->
    pure (ExpSyntax (Located sp UnitType))
  ExpSyntax (Located _ (FunctionType _ [single] _)) ->
    pure (ExpSyntax single)
  ExpSyntax (Located _ (FunctionType _ ps _)) ->
    pure (ExpSyntax (Located sp (TupleType ps)))
  _ -> do
    reportErr "E1073" sp "`Params` expects a function type"
      (Just "pass a function type such as `fn(Int, Bool) -> Str`")
    pure (ExpSyntax (Located sp InvalidType))

applySyncFn :: Span -> Expanded -> Eval Expanded
applySyncFn sp expanded = case expanded of
  ExpSyntax (Located fsp (UnsafeType caps (Located isp (FunctionType _ ps ret)))) ->
    pure (ExpSyntax (Located fsp (UnsafeType caps (Located isp (FunctionType False ps ret)))))
  ExpSyntax (Located fsp (FunctionType _ ps ret)) ->
    pure (ExpSyntax (Located fsp (FunctionType False ps ret)))
  _ -> do
    reportErr "E1073" sp "`SyncFn` expects a function type"
      (Just "pass a function type such as `async fn(Int) -> Str`")
    pure (ExpSyntax (Located sp InvalidType))

applyAsyncFn :: Span -> Expanded -> Eval Expanded
applyAsyncFn sp expanded = case expanded of
  ExpSyntax (Located fsp (UnsafeType caps (Located isp (FunctionType _ ps ret)))) ->
    pure (ExpSyntax (Located fsp (UnsafeType caps (Located isp (FunctionType True ps ret)))))
  ExpSyntax (Located fsp (FunctionType _ ps ret)) ->
    pure (ExpSyntax (Located fsp (FunctionType True ps ret)))
  _ -> do
    reportErr "E1073" sp "`AsyncFn` expects a function type"
      (Just "pass a function type such as `fn(Int) -> Str`")
    pure (ExpSyntax (Located sp InvalidType))

applyPureFn :: Span -> Expanded -> Eval Expanded
applyPureFn sp expanded = case expanded of
  ExpSyntax (Located _ (UnsafeType _ inner)) -> pure (ExpSyntax inner)
  ExpSyntax (Located fsp fn@(FunctionType _ _ _)) -> pure (ExpSyntax (Located fsp fn))
  _ -> do
    reportErr "E1073" sp "`PureFn` expects a function type"
      (Just "pass a function type such as `unsafe(io) fn(Int) -> Str`")
    pure (ExpSyntax (Located sp InvalidType))

{-| Compile-time URL route pattern extractor: splits on `/`, takes the
    identifier after each `:`, deduplicates preserving order, and produces a
    flat immutable `Str` record. -}
applyRouteParams :: Span -> Expanded -> Eval Expanded
applyRouteParams sp expanded = case expanded of
  ExpSyntax (Located _ (TemplateType (StringLiteralTypeExpr pattern))) ->
    let names = extractRouteParamNames pattern
        strTy = Located sp (NamedType (ModuleName ("Str" :| [])) [])
        fields =
          [ Located sp (FieldDeclaration False [] (Located sp nm) strTy)
          | nm <- names
          ]
     in pure (ExpRecord sp fields)
  _ -> do
    reportErr "E1073" sp "`RouteParams` expects a string literal route pattern"
      (Just "write e.g. `RouteParams[\"/users/:userId/posts/:postId\"]`")
    pure (ExpSyntax (Located sp InvalidType))
 where
  extractRouteParamNames pat =
    dedup Set.empty
      [ name
      | seg <- Text.splitOn "/" pat
      , Just rest <- [Text.stripPrefix ":" seg]
      , let name = Text.takeWhile identChar rest
      , Just (c, _) <- [Text.uncons name]
      , not (isDigit c)
      ]
  -- A parameter's name is the identifier after `:`; the rest of the segment is literal.
  identChar c = isAlphaNum c || c == '_'
  dedup _ [] = []
  dedup seen (x : xs)
    | Set.member x seen = dedup seen xs
    | otherwise = x : dedup (Set.insert x seen) xs

{-| What a pattern says of a type that may hold open parameters. -}
data PatternAnswer
  = Matched !(Map Text Expanded)
  | Refused
  | Undecided

{-| Run a match and decide it for every type the open parameters stand for. A
    match with each parameter standing for itself holds for all of them; a
    refusal holds when the relaxed match refuses too. Anything else depends on
    the type a caller chooses and is reported. -}
answerPattern :: EvalEnv -> Span -> (EvalEnv -> Maybe (Map Text Expanded)) -> Eval PatternAnswer
answerPattern env sp match = case match env of
  Just bindings -> pure (Matched bindings)
  Nothing
    | Set.null (envOpen env) || isNothing (match env{envRelaxed = True}) -> pure Refused
    | otherwise -> do
        reportErr "E1078" sp
          "the condition depends on a type parameter, so its answer is not known here"
          (Just "apply the template to a known type, or write `fn name[T extends _]` so the function is built for each type")
        pure Undecided

{-| Whether a type is an open parameter, or is read from one, while an open
    parameter answers every pattern. -}
answersAll :: EvalEnv -> Expanded -> Bool
answersAll env actual = case actual of
  ExpSyntax (Located _ (NamedType path _)) -> openName env path
  _ -> False

openName :: EvalEnv -> ModuleName -> Bool
openName env path = envRelaxed env && Set.member (Text.takeWhile (/= '.') (moduleNameText path)) (envOpen env)

{-| Equality of two types, where an open parameter equals every type while
    matching is relaxed. -}
agree :: EvalEnv -> Expanded -> Expanded -> Bool
agree env a b = case (a, b) of
  _ | answersAll env a || answersAll env b -> True
  (ExpSyntax s1, ExpSyntax s2) -> agreeSyntax env s1 s2
  (ExpRecord _ f1, ExpRecord _ f2) ->
    length f1 == length f2
      && all (\(Located _ x, Located _ y) ->
            locatedValue (fieldName x) == locatedValue (fieldName y)
              && fieldMutable x == fieldMutable y
              && agreeSyntax env (fieldType x) (fieldType y))
          (zip f1 f2)
  _ -> False

agreeSyntax :: EvalEnv -> Located TypeSyntax -> Located TypeSyntax -> Bool
agreeSyntax env (Located _ a) (Located _ b) = case (a, b) of
  (NamedType p1 a1, NamedType p2 a2)
    | openName env p1 || openName env p2 -> True
    | otherwise -> moduleNameText p1 == moduleNameText p2 && together a1 a2
  (NamedType p1 _, _) | openName env p1 -> True
  (_, NamedType p2 _) | openName env p2 -> True
  (ReferenceType m1 t1, ReferenceType m2 t2) -> m1 == m2 && agreeSyntax env t1 t2
  (TupleType t1, TupleType t2) -> together t1 t2
  (FunctionType a1 p1 r1, FunctionType a2 p2 r2) -> a1 == a2 && together p1 p2 && agreeSyntax env r1 r2
  (UnitType, UnitType) -> True
  _ -> False
 where
  together xs ys = length xs == length ys && and (zipWith (agreeSyntax env) xs ys)

{-| Structural type pattern matcher with `infer`, constrained
    `infer U extends Bound`, repeated `infer` consistency, and mutability
    invariance. -}
matchTypePat :: EvalEnv -> Located TypeSyntax -> Expanded -> Map Text Expanded -> Maybe (Map Text Expanded)
matchTypePat env (Located patSp pat) actual acc = case pat of
  NamedType path [] | moduleNameText path == "_" -> Just acc
  TemplateType (InferTypeExpr (Located _ name) maybeBound) -> do
    acc' <- case maybeBound of
      Nothing -> Just acc
      Just boundPat -> matchTypePat env boundPat actual acc
    case Map.lookup name acc' of
      Nothing -> Just (Map.insert name actual acc')
      Just prev -> if agree env (writtenExpanded prev) (writtenExpanded actual) then Just acc' else Nothing
  _ | answersAll env actual -> Just acc
  TemplateType (SpreadTypeExpr _) -> matchTypePat env (Located patSp (TupleType [Located patSp pat])) actual acc
  TupleType patTs -> case actual of
    ExpSyntax (Located actSp actSyn)
      | Just actTs <- elementsOf actSyn
      , Just Alignment{alignedElements, alignedRest} <- alignRest patTs actTs -> do
          acc' <- foldM (\m (p, t) -> matchTypePat env p (ExpSyntax t) m) acc alignedElements
          case alignedRest of
            Nothing -> Just acc'
            Just (restPat, rest) -> matchTypePat env restPat (ExpSyntax (packed actSp rest)) acc'
    _ -> Nothing
  NamedType path _ | openName env path -> Just acc
  _ | ExpSyntax (Located _ carried) <- actual, isPacked carried ->
        matchTypePat env (Located patSp pat) (writtenExpanded actual) acc
  TemplateType (RecordShapeExpr reqFields) -> case actual of
    ExpRecord _ hasFields -> matchFields env reqFields hasFields acc
    ExpSyntax (Located _ (NamedType path [])) ->
      case Map.lookup (moduleNameText path) (envTypes env) of
        Just td -> case locatedValue (typeDefinition td) of
          RecordDefinition hasFields -> matchFields env reqFields hasFields acc
          _ -> Nothing
        Nothing -> Nothing
    _ -> Nothing
  TemplateType (VariadicFnTypeExpr reqAsync maybeParamInfer retPat) -> case actual of
    ExpSyntax (Located fsp (FunctionType isAsync ps ret))
      | isAsync == reqAsync -> do
          let acc1 = case maybeParamInfer of
                Nothing -> acc
                Just (Located _ pname) ->
                  let pSyn = if null ps then UnitType else TupleType ps
                   in Map.insert pname (ExpSyntax (Located fsp pSyn)) acc
          matchTypePat env retPat (ExpSyntax ret) acc1
    _ -> Nothing
  ReferenceType patMut inner -> case actual of
    ExpSyntax (Located _ (ReferenceType isMut held))
      | patMut == isMut -> matchTypePat env inner (ExpSyntax held) acc
    _ -> Nothing
  NamedType path patArgs@(_ : _) -> case actual of
    ExpSyntax (Located _ (NamedType ap actArgs))
      | sameNominalHead env path ap, length patArgs == length actArgs ->
          foldM (\m (p, t) -> matchTypePat env p (ExpSyntax t) m) acc (zip patArgs actArgs)
    _ -> Nothing
  NamedType path [] ->
    let nm = moduleNameText path
     in case Map.lookup nm (envBindings env) of
          Just boundVal -> case boundVal of
            ExpRecord _ reqFs -> matchTypePat env (Located patSp (TemplateType (RecordShapeExpr reqFs))) actual acc
            _ -> if agree env (writtenExpanded boundVal) actual then Just acc else Nothing
          Nothing -> case Map.lookup nm (envTypes env) of
            Just td -> case locatedValue (typeDefinition td) of
              RecordDefinition reqFs -> matchTypePat env (Located patSp (TemplateType (RecordShapeExpr reqFs))) actual acc
              _ -> matchExact path actual acc
            Nothing -> matchExact path actual acc
  FunctionType isAsync patPs patRet -> case actual of
    ExpSyntax (Located _ (FunctionType a ps ret))
      | isAsync == a, length patPs == length ps -> do
          acc' <- foldM (\m (p, t) -> matchTypePat env p (ExpSyntax t) m) acc (zip patPs ps)
          matchTypePat env patRet (ExpSyntax ret) acc'
    _ -> Nothing
  _ -> if agree env (ExpSyntax (Located patSp pat)) actual then Just acc else Nothing
 where
  matchExact path act m = case act of
    ExpSyntax (Located _ (NamedType ap [])) | sameNominalHead env path ap -> Just m
    _ -> Nothing

  sameNominalHead e p1 p2 =
    let n1 = moduleNameText p1
        n2 = moduleNameText p2
     in n1 == n2
          || case (Map.lookup n1 (envTypes e), Map.lookup n2 (envTypes e)) of
               (Just td1, Just td2) -> locatedSpan (typeName td1) == locatedSpan (typeName td2)
               _ -> False

matchFields
  :: EvalEnv
  -> [Located FieldDeclaration]
  -> [Located FieldDeclaration]
  -> Map Text Expanded
  -> Maybe (Map Text Expanded)
matchFields _ [] _ acc = Just acc
matchFields env (Located _ req : rest) hasFields acc =
  let reqName = locatedValue (fieldName req)
   in case [fd | Located _ fd <- hasFields, locatedValue (fieldName fd) == reqName] of
        [] -> Nothing
        (has : _) ->
          if fieldMutable req
            then
              if fieldMutable has && invariantShape env (fieldType req) (fieldType has)
                then do
                  acc' <- matchTypePat env (fieldType req) (ExpSyntax (fieldType has)) acc
                  matchFields env rest hasFields acc'
                else Nothing
            else do
              acc' <- matchTypePat env (fieldType req) (ExpSyntax (fieldType has)) acc
              matchFields env rest hasFields acc'

{-| A `mut` field is invariant: its type must have exactly the pattern's shape.
    `infer` and `_` accept any type, a record pattern names every field of the
    record with the same `mut`, and the rest compares position by position. -}
invariantShape :: EvalEnv -> Located TypeSyntax -> Located TypeSyntax -> Bool
invariantShape env pat@(Located _ p) has@(Located _ h) = case (p, h) of
  (NamedType path [], _) | moduleNameText path == "_" -> True
  (TemplateType (InferTypeExpr _ _), _) -> True
  _ | answersAll env (ExpSyntax has) -> True
  (TemplateType (RecordShapeExpr reqFs), NamedType hp []) ->
    case Map.lookup (moduleNameText hp) (envTypes env) of
      Just td | RecordDefinition hasFs <- locatedValue (typeDefinition td) ->
        length reqFs == length hasFs && all (sameField hasFs) reqFs
      _ -> False
  (NamedType pp pas@(_ : _), NamedType hp has')
    | moduleNameText pp == moduleNameText hp, length pas == length has' ->
        and (zipWith (invariantShape env) pas has')
  (NamedType pp [], _)
    | Just bound <- Map.lookup (moduleNameText pp) (envBindings env) -> agree env (writtenExpanded bound) (ExpSyntax has)
  (TupleType pts, TupleType hts) | length pts == length hts -> and (zipWith (invariantShape env) pts hts)
  (FunctionType pa pps pr, FunctionType ha hps hr)
    | pa == ha, length pps == length hps ->
        and (zipWith (invariantShape env) pps hps) && invariantShape env pr hr
  _ -> agreeSyntax env pat has
 where
  sameField hasFs (Located _ req) =
    case [fd | Located _ fd <- hasFs, locatedValue (fieldName fd) == locatedValue (fieldName req)] of
      (fd : _) -> fieldMutable fd == fieldMutable req && invariantShape env (fieldType req) (fieldType fd)
      [] -> False

{-| A type as a program reads it, for comparing with one that was written. -}
writtenExpanded :: Expanded -> Expanded
writtenExpanded expanded = case expanded of
  ExpSyntax carried -> ExpSyntax (written carried)
  _ -> expanded

hoistDecl :: Located Declaration -> Eval ()
hoistDecl decl = Eval $ \s -> ((), s{stChanged = True, stHoistedRev = decl : stHoistedRev s})

{-| Generate `try<TypeName>(self: Base) -> Result[TypeName, Str]` for a
    proof-carrying refinement type `type Port = Int where self >= 1 && self <= 65535`,
    matching `PuduPhase345.tryRefined_sound`. -}
buildRefinedCtorDecl
  :: Span
  -> Visibility
  -> Text
  -> Located TypeSyntax
  -> Located Expression
  -> Located Declaration
buildRefinedCtorDecl sp vis tname baseSyn predExpr =
  let g i = generatedSpan i sp sp
      ctorName = "try" <> tname
      selfParam = Located (g 1) (Parameter (Located (g 2) "self") (Just baseSyn) Nothing)
      typeSyn = Located (g 3) (NamedType (ModuleName (tname :| [])) [])
      strSyn = Located (g 4) (NamedType (ModuleName ("Str" :| [])) [])
      retSyn = Located (g 5) (NamedType (ModuleName ("Result" :| [])) [typeSyn, strSyn])
      selfRef = Located (g 6) (NameExpression ("self" :| []))
      recExpr = Located (g 7) (RecordExpression (ModuleName (tname :| [])) [Located (g 8) (FieldInit (Located (g 9) "value") (Just selfRef))])
      okExpr = Located (g 10) (CallExpression (Located (g 11) (NameExpression ("Ok" :| []))) [recExpr])
      errMsg = Located (g 12) (LiteralExpression (StringValue (tname <> " refinement violated")))
      errExpr = Located (g 13) (CallExpression (Located (g 14) (NameExpression ("Err" :| []))) [errMsg])
      thenBlk = Located (g 15) (Block [] (Just okExpr))
      elseExpr = Located (g 16) (BlockExpression (Located (g 17) (Block [] (Just errExpr))))
      ifExpr = Located (g 18) (IfExpression predExpr thenBlk (Just elseExpr))
      fnBody = Located (g 19) (BlockBody (Located (g 20) (Block [] (Just ifExpr))))
      fnDecl =
        Function
          { functionVisibility = vis
          , functionAsync = False
          , functionUnsafe = Nothing
          , functionComptime = False
          , functionName = Located (g 21) ctorName
          , functionTypeParams = []
          , functionParameters = [selfParam]
          , functionReturn = Just retSyn
          , functionConstraints = []
          , functionBody = Just fnBody
          , functionAttributes = []
          }
   in Located (g 22) (FunctionDeclaration fnDecl)

{-| Expand a tuple type element list, splicing any variadic `..T` spreads. -}
expandTupleElems :: EvalEnv -> [Located TypeSyntax] -> Eval [Located TypeSyntax]
expandTupleElems env elems = concat <$> mapM expandOne elems
 where
  expandOne (Located _ (TemplateType (SpreadTypeExpr inner))) = do
    markChanged
    e <- evalType env inner
    pure (tupleElementsOf e)
  expandOne item = (: []) <$> evalToSyntax env item

tupleElementsOf :: Expanded -> [Located TypeSyntax]
tupleElementsOf expanded = case expanded of
  ExpSyntax (Located _ (TupleType ts)) -> ts
  ExpSyntax (Located _ UnitType) -> []
  ExpSyntax syn -> [syn]
  ExpRecord rSp fs -> [Located rSp (TemplateType (RecordShapeExpr fs))]
  ExpSum _ _ -> []

buildTupleExp :: Span -> [Located TypeSyntax] -> Expanded
buildTupleExp sp = ExpSyntax . packed sp

applyRenameKeys :: Span -> Text -> (Text -> Text -> Text) -> Expanded -> Expanded -> Eval Expanded
applyRenameKeys sp opName combine recExp litExp = case litExp of
  ExpSyntax (Located _ (TemplateType (StringLiteralTypeExpr affix))) ->
    applyKeyTransform sp opName (combine affix) recExp
  _ -> do
    reportErr "E1073" sp ("`" <> opName <> "` expects a string literal affix") Nothing
    pure (ExpSyntax (Located sp InvalidType))

applyKeyTransform :: Span -> Text -> (Text -> Text) -> Expanded -> Eval Expanded
applyKeyTransform sp opName transform recExp = case recExp of
  ExpRecord rSp fs -> do
    renamed <- foldM renameOne (Set.empty, []) fs
    pure (ExpRecord rSp (reverse (snd renamed)))
  _ -> do
    reportErr "E1071" sp ("`" <> opName <> "` requires a record type") Nothing
    pure (ExpSyntax (Located sp InvalidType))
 where
  renameOne (seen, acc) (Located fsp fd) =
    let newNm = transform (locatedValue (fieldName fd))
     in if Set.member newNm seen
          then do
            reportErr "E1070" fsp ("key transform `" <> opName <> "` produced duplicate field `" <> newNm <> "`") Nothing
            pure (seen, acc)
          else
            pure (Set.insert newNm seen, Located fsp fd{fieldName = Located (locatedSpan (fieldName fd)) newNm} : acc)

camelToSnake :: Text -> Text
camelToSnake = Text.pack . go False . Text.unpack
 where
  go _ [] = []
  go prevLower (c : cs)
    | isUpper c && prevLower = '_' : toLower c : go False cs
    | isUpper c = toLower c : go False cs
    | otherwise = c : go (c /= '_') cs

-- | Leading and trailing underscores stay as written; an underscore run
-- between two characters is removed and the next letter capitalized.
snakeToCamel :: Text -> Text
snakeToCamel name = lead <> Text.concat (joinWords (Text.splitOn "_" body)) <> trail
 where
  (lead, rest) = Text.span (== '_') name
  body = Text.dropWhileEnd (== '_') rest
  trail = Text.takeWhileEnd (== '_') rest
  joinWords ws = case filter (not . Text.null) ws of
    [] -> []
    w : more -> w : map capitalize more
  capitalize w = case Text.uncons w of
    Just (c, cs) -> Text.cons (toUpper c) cs
    Nothing -> w

{-| Compile-time query parameter extractor matching `PuduPhase345.queryParamNames`:
    `QueryParams["page,limit,sort"]` -> `{ page: Option[Str], limit: Option[Str], sort: Option[Str] }`. -}
applyQueryParams :: Span -> Expanded -> Eval Expanded
applyQueryParams sp expanded = case expanded of
  ExpSyntax (Located _ (TemplateType (StringLiteralTypeExpr spec))) ->
    let names = dedup Set.empty [Text.strip s | s <- Text.splitOn "," spec, not (Text.null (Text.strip s))]
        strTy = Located sp (NamedType (ModuleName ("Str" :| [])) [])
        optStrTy = Located sp (NamedType (ModuleName ("Option" :| [])) [strTy])
        fields = [Located sp (FieldDeclaration False [] (Located sp nm) optStrTy) | nm <- names]
     in pure (ExpRecord sp fields)
  _ -> do
    reportErr "E1073" sp "`QueryParams` expects a comma-separated string literal"
      (Just "write e.g. `QueryParams[\"page,limit,sort\"]`")
    pure (ExpSyntax (Located sp InvalidType))
 where
  dedup _ [] = []
  dedup seen (x : xs)
    | Set.member x seen = dedup seen xs
    | otherwise = x : dedup (Set.insert x seen) xs

{-| Reorder record fields by descending natural C11 alignment (8, 4, 1) to
    eliminate struct padding, matching `PuduPhase345.packFields`. -}
applyPacked :: Span -> Expanded -> Eval Expanded
applyPacked sp expanded = case expanded of
  ExpRecord rSp fs ->
    let sorted = sortOn (Down . c11AlignOf . fieldType . locatedValue) fs
     in pure (ExpRecord rSp sorted)
  _ -> do
    reportErr "E1071" sp "`Packed` requires a record type" Nothing
    pure (ExpSyntax (Located sp InvalidType))
 where
  c11AlignOf (Located _ syn) = case syn of
    NamedType path _ -> case moduleNameText path of
      "Bool" -> (1 :: Int)
      "UInt8" -> 1
      "Int8" -> 1
      "UInt16" -> 2
      "Int16" -> 2
      "Char" -> 4
      "Int32" -> 4
      "UInt32" -> 4
      "Float32" -> 4
      _ -> 8
    _ -> 8

{-| Extract the payload type of a single variant from sum type `S`,
    typo-checked (`E1071` on unknown variant). -}
applyVariantPayload :: Span -> Expanded -> [Located Text] -> Eval Expanded
applyVariantPayload sp sumExp keys = case (sumExp, keys) of
  (ExpSum _ vs, [Located ksp targetName]) ->
    case [variantPayload v | Located _ v <- vs, locatedValue (variantName v) == targetName] of
      UnitPayload : _ -> pure (ExpSyntax (Located sp UnitType))
      TuplePayload [single] : _ -> pure (ExpSyntax single)
      TuplePayload ts : _ -> pure (ExpSyntax (Located sp (TupleType ts)))
      RecordPayload fs : _ -> pure (ExpRecord sp fs)
      [] -> do
        reportErr "E1071" ksp ("unknown variant `" <> targetName <> "` in sum type")
          (Just "check the variant name against the sum type's declared variants")
        pure (ExpSyntax (Located sp InvalidType))
  (ExpSum _ _, _) -> do
    reportErr "E1071" sp "`VariantPayload` requires a single variant name key set such as `#{Circle}`" Nothing
    pure (ExpSyntax (Located sp InvalidType))
  _ -> do
    reportErr "E1071" sp "`VariantPayload` requires a sum type" Nothing
    pure (ExpSyntax (Located sp InvalidType))
