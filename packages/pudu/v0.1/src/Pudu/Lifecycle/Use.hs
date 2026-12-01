{-| @Lifecycle.Use — judges each use of a loaded module's declaration against
    that declaration's lifecycle.

    A use is an imported item, a qualified value `Module.name`, or a qualified
    type in a signature, annotation or field. Uses inside the declaring package
    are exempt; a use inside a declaration that is itself deprecated, or
    unstable behind the same feature, is exempt from that warning. At most one
    warning is raised per use. -}
module Pudu.Lifecycle.Use
  ( Loaded
  , Judgement (..)
  , judgeUses
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, mapMaybe)
import Data.Set (Set)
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
  , Parameter (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Frontend.Syntax.Walk (declarationExpressions)
import Pudu.Lifecycle.Constants (deprecatedUse, unstableUse)
import Pudu.Lifecycle.Value
import Pudu.Package.Version (renderVersion)
import Pudu.Source (Span)

{-| Every loaded module's lifecycle table, keyed by module name. -}
type Loaded = Map Text (Map LifecycleKey Lifecycle)

{-| One warning to raise: its code, where, the message and the help. -}
data Judgement = Judgement
  { judgementCode :: !Text
  , judgementSpan :: !Span
  , judgementMessage :: !Text
  , judgementHelp :: !Text
  }
  deriving stock (Eq, Show)

{-| One reference to a loaded declaration, and the lifecycle of the
    declaration that holds it. -}
data Use = Use
  { useSpan :: !Span
  , useOwner :: !Text
  , useName :: !Text
  , useWithin :: !Lifecycle
  }

{-| The warnings a module's uses earn, given the features its package accepts. -}
judgeUses :: ModuleName -> Set Text -> Loaded -> Map LifecycleKey Lifecycle -> [Located Import] -> [Located Declaration] -> [Judgement]
judgeUses home accepted loaded own imports declarations =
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
        case (lifecycleStability found, lifecycleDeprecation found) of
          (Unstable feature, _)
            | not (Set.member feature accepted) && not (withinFeature feature (useWithin use)) ->
                Just (Judgement unstableUse (useSpan use) (path <> " is unstable (feature \"" <> feature <> "\")")
                  ("add \"" <> feature <> "\" to [unstable] features in pudu.toml to accept changes to it"))
          (_, Just deprecation)
            | not (deprecated (useWithin use)) ->
                Just (Judgement deprecatedUse (useSpan use) (path <> " is deprecated since " <> renderVersion (deprecatedIn deprecation))
                  (deprecationNote deprecation <> maybe "" ("; use " <>) (lifecycleUseInstead found)))
          _ -> Nothing
  samePackage owner = Text.takeWhile (/= '.') owner == Text.takeWhile (/= '.') (moduleNameText home)
  withinFeature feature within = lifecycleStability within == Unstable feature
  deprecated within = maybe False (const True) (lifecycleDeprecation within)

moduleNameSegments' :: ModuleName -> NonEmpty Text
moduleNameSegments' (ModuleName segments) = segments

-- The name a top-level declaration's lifecycle is keyed by.
topName :: Declaration -> Maybe Text
topName declaration = case declaration of
  BindingDeclaration _ _ (Located _ name) _ _ _ -> Just name
  FunctionDeclaration value -> Just (locatedValue (functionName value))
  TypeDeclaration value -> Just (locatedValue (typeName value))
  _ -> Nothing

-- The types a declaration's signature, annotation or fields write.
declarationTypes :: Declaration -> [Located TypeSyntax]
declarationTypes declaration = case declaration of
  BindingDeclaration _ _ _ annotation _ _ -> maybe [] pure annotation
  FunctionDeclaration value -> signature value
  TypeDeclaration value -> case locatedValue (typeDefinition value) of
    RecordDefinition fields -> map (fieldType . locatedValue) fields
    SumDefinition variants -> concatMap (payload . variantPayload . locatedValue) variants
    AliasDefinition target -> [target]
    InvalidDefinition -> []
  _ -> []
 where
  signature value =
    mapMaybe (parameterType . locatedValue) (functionParameters value) <> maybe [] pure (functionReturn value)
  payload found = case found of
    UnitPayload -> []
    TuplePayload members -> members
    RecordPayload fields -> map (fieldType . locatedValue) fields
