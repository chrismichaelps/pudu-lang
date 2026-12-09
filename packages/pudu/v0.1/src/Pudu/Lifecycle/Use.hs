{-| @Lifecycle.Use — use-site lifecycle diagnostics: E3113, W3006, W3005 -}
module Pudu.Lifecycle.Use
  ( Loaded
  , Judgement (..)
  , judgeUses
  , missingSince
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, mapMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Expression (..)
  , FieldDeclaration (..)
  , Function (..)
  , Import (..)
  , Macro (..)
  , Trait (..)
  , Visibility (..)
  , Parameter (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Frontend.Syntax.Walk (declarationExpressions)
import Pudu.Lifecycle.Constants (deprecatedUse, languagePackages, sinceMissing, targetUnavailable, unstableUse)
import Pudu.Lifecycle.Settings (LifecycleSettings (..))
import Pudu.Lifecycle.Value
import Pudu.Package.Version (renderVersion)
import Pudu.Source (Span)

{-| Every loaded module's lifecycle table, keyed by module name. -}
type Loaded = Map Text (Map LifecycleKey Lifecycle)

{-| One use-site diagnostic. -}
data Judgement = Judgement
  { judgementFatal :: !Bool
  , judgementCode :: !Text
  , judgementSpan :: !Span
  , judgementMessage :: !Text
  , judgementHelp :: !Text
  }
  deriving stock (Eq, Show)

{-| A reference to a loaded declaration and the lifecycle of its enclosing declaration. -}
data Use = Use
  { useSpan :: !Span
  , useOwner :: !Text
  , useName :: !Text
  , useWithin :: !Lifecycle
  }

{-| Diagnostics for a module's uses; at most one per use, in the order E3113, W3006, W3005. -}
judgeUses :: ModuleName -> LifecycleSettings -> Loaded -> Map LifecycleKey Lifecycle -> [Located Import] -> [Located Declaration] -> [Judgement]
judgeUses home settings loaded own imports declarations =
  mapMaybe judge (itemUses <> concatMap declarationUses declarations)
 where
  qualifiers = Map.fromList (concatMap qualifierOf imports)
  qualifierOf (Located _ value) =
    let target = locatedValue (importModule value)
        written = maybe (NonEmpty.last (moduleNameSegments' target)) locatedValue (importAlias value)
     in [(written, moduleNameText target), (moduleNameText target, moduleNameText target)]
  itemUses =
    [ Use at (moduleNameText (locatedValue (importModule value))) item unannotated
    | Located _ value <- imports
    , Located at item <- importItems value
    ]
  declarationUses located@(Located _ declaration) =
    let within = fromMaybe unannotated (topName declaration >>= \name -> Map.lookup (TopKey name) own)
     in map (\(at, owner, name) -> Use at owner name within)
          (concatMap qualifiedValue (declarationExpressions located) <> concatMap qualifiedType (declarationTypes declaration))
  qualifiedValue (Located at expression) = case expression of
    NameExpression segments -> maybe [] (\(owner, name) -> [(at, owner, name)]) (split segments)
    MemberExpression (Located _ (NameExpression segments)) (Located _ member) ->
      maybe [] (\(owner, name) -> [(at, owner, name)]) (split (segments <> (member :| [])))
    _ -> []
  qualifiedType (Located at written) = case written of
    NamedType (ModuleName segments) arguments ->
      maybe [] (\(owner, name) -> [(at, owner, name)]) (split segments) <> concatMap qualifiedType arguments
    ReferenceType _ inner -> qualifiedType inner
    TupleType members -> concatMap qualifiedType members
    FunctionType _ parameters result -> concatMap qualifiedType (result : parameters)
    UnsafeType _ inner -> qualifiedType inner
    _ -> []
  split segments = case NonEmpty.toList segments of
    _ : _ : _ ->
      let name = NonEmpty.last segments
          qualifier = Text.intercalate "." (NonEmpty.init segments)
       in (\owner -> (owner, name)) <$> Map.lookup qualifier qualifiers
    _ -> Nothing
  judge use
    | samePackage (useOwner use) = Nothing
    | otherwise = do
        table <- Map.lookup (useOwner use) loaded
        found <- Map.lookup (TopKey (useName use)) table
        let path = useOwner use <> "." <> useName use
        case (unavailable (useOwner use) found, lifecycleStability found, lifecycleDeprecation found) of
          (Just (since, target), _, _) ->
            Just (Judgement True targetUnavailable (useSpan use)
              (path <> " is not available in " <> renderVersion target)
              (path <> " is exported since " <> renderVersion since <> "; raise package.language to \">="
                <> renderVersion since <> "\", or avoid " <> path))
          (_, Unstable feature, _)
            | not (Set.member feature (settingsFeatures settings)) && not (withinFeature feature (useWithin use)) ->
                Just (Judgement False unstableUse (useSpan use) (path <> " is unstable (feature \"" <> feature <> "\")")
                  ("add \"" <> feature <> "\" to [unstable] features in pudu.toml to accept changes to it"))
          (_, _, Just deprecation)
            | not (deprecated (useWithin use)) ->
                Just (Judgement False deprecatedUse (useSpan use) (path <> " is deprecated since " <> renderVersion (deprecatedIn deprecation))
                  (deprecationNote deprecation <> maybe "" ("; use " <>) (lifecycleUseInstead found)))
          _ -> Nothing
  unavailable owner found = case (settingsTarget settings, lifecycleSince found) of
    (Just target, Just since)
      | since > target, Set.member (Text.takeWhile (/= '.') owner) languagePackages -> Just (since, target)
    _ -> Nothing
  samePackage owner = Text.takeWhile (/= '.') owner == Text.takeWhile (/= '.') (moduleNameText home)
  withinFeature feature within = lifecycleStability within == Unstable feature
  deprecated within = maybe False (const True) (lifecycleDeprecation within)

moduleNameSegments' :: ModuleName -> NonEmpty Text
moduleNameSegments' (ModuleName segments) = segments

-- Lifecycle key name of a top-level declaration.
topName :: Declaration -> Maybe Text
topName declaration = case declaration of
  BindingDeclaration _ _ (Located _ name) _ _ _ -> Just name
  FunctionDeclaration value -> Just (locatedValue (functionName value))
  TypeDeclaration value -> Just (locatedValue (typeName value))
  _ -> Nothing

-- Types written in a declaration's signature, annotation or fields.
declarationTypes :: Declaration -> [Located TypeSyntax]
declarationTypes declaration = case declaration of
  BindingDeclaration _ _ _ annotation _ _ -> maybe [] pure annotation
  FunctionDeclaration value -> signature value
  TypeDeclaration value -> case locatedValue (typeDefinition value) of
    RecordDefinition fields -> map (fieldType . locatedValue) fields
    ExtendedRecordDefinition base fields -> base : map (fieldType . locatedValue) fields
    SumDefinition variants -> concatMap (payload . variantPayload . locatedValue) variants
    AliasDefinition target -> [target]
    RefinedDefinition target _ -> [target]
    InvalidDefinition -> []
  _ -> []
 where
  signature value =
    mapMaybe (parameterType . locatedValue) (functionParameters value) <> maybe [] pure (functionReturn value)
  payload found = case found of
    UnitPayload -> []
    TuplePayload members -> members
    RecordPayload fields -> map (fieldType . locatedValue) fields

{-| W3007 for each exported top-level declaration without an effective `since`,
    when the manifest requires one. -}
missingSince :: LifecycleSettings -> Map LifecycleKey Lifecycle -> [Located Declaration] -> [Judgement]
missingSince settings own declarations
  | not (settingsRequireSince settings) = []
  | otherwise =
      [ Judgement False sinceMissing at (name <> " is exported without @since")
          "write @since(\"MAJOR.MINOR.PATCH\") on the declaration or the module header"
      | Located _ declaration <- declarations
      , Just (Located at name) <- [exportedName declaration]
      , maybe True (null . lifecycleSince) (Map.lookup (TopKey name) own)
      ]

-- Name of an exported function, type, constant, trait or macro.
exportedName :: Declaration -> Maybe (Located Text)
exportedName declaration = case declaration of
  BindingDeclaration Exported _ name _ _ _ -> Just name
  FunctionDeclaration value | functionVisibility value == Exported -> Just (functionName value)
  TypeDeclaration value | typeVisibility value == Exported -> Just (typeName value)
  TraitDeclaration value | traitVisibility value == Exported -> Just (traitName value)
  MacroDeclaration value | macroVisibility value == Exported -> Just (macroName value)
  _ -> Nothing
