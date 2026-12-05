{-| @Type.Module — exposes the typing boundary -}
module Pudu.Type
  ( ModuleTypes (..)
  , Scheme (..)
  , SubscriptKey (..)
  , Type (..)
  , TypeInfo (..)
  , checkTypes
  , DeclaredShapes
  , declaredRecords
  , declaredSums
  , declaredShapesWith
  , checkTypesDetailed
  , checkTypesWith
  , deriveDefinitionTypes
  , overlayTypes
  , renderType
  , typeAt
  , typeAtOffsets
  , narrowestAt
  , narrowestSpanAt
  , widestWithin
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import Pudu.Diagnostic (Diagnostic)
import Pudu.Ownership (ownedBinderKind)
import Pudu.Semantic (resolveModule, writableReferences)
import Pudu.Frontend.Syntax.Tree (Module (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Source (Span, sameSpanSource, spanEnd, spanOrigin, spanStart, unOffset)
import Pudu.Type.Check (checkModule)
import qualified Pudu.Type.Check as Check
import Pudu.Type.Env (SubscriptKey (..))
import Pudu.Type.Env (DeclaredTypes (..), evalChecker)
import Pudu.Type.Check.Import (collectImportedDeclared)
import Pudu.Type.Formation (collectDeclared, collectDeclaredFrom)
import Pudu.Type.Interface.Graph (ImportTypes)
import Pudu.Type.Value (ProviderSelection, OwnerSelection, NominalId, Scheme (..), Type (..), renderType)
import Data.Text (Text)

{-| @Type.Info — the type each checked expression was given, keyed by the span
    it occupies. Tooling reads it to answer "what is this?" without re-running
    the checker. -}
data TypeInfo = TypeInfo (Map (Int, Int) Type) (Map Span Type)
  deriving stock (Eq, Show)

checkTypes :: Module -> (TypeInfo, [Diagnostic])
checkTypes moduleValue =
  let (entries, diagnostics) = checkModule (writableIn moduleValue) moduleValue
   in (typeInfoFor moduleValue entries, diagnostics)

{-| The uses of `var` bindings, for a caller that has not resolved the module
    itself. The checker takes them from resolution rather than scoping names a
    second time. -}
writableIn :: Module -> Set Span
writableIn = writableReferences . fst . resolveModule

{-| @Type.ModuleTypes — one check's full result.

    `moduleSchemes` is the compiler's own answer for every module-scope name:
    the generalised type inference settled on, with the bounds it must prove.
    Documentation and search read it so that what a tool reports and what the
    compiler believes cannot disagree. -}
data ModuleTypes = ModuleTypes
  {-| Tooling's lookup index is derived on demand; diagnostics and executable
      products must not build a map that their callers never read. -}
  { moduleTypeInfo :: ~TypeInfo
  , moduleSchemes :: ![(Text, Scheme)]
  {-| What inference settled on for each integer literal, by span.

      A literal written without a suffix is not a platform `Int` merely because
      it was written plainly, and only the checker knows what it became. The
      same map marks each binder that owns a value needing drop with
      `ownedBinderKind`, so the fact travels wherever literal kinds do. -}
  , moduleIntegerKinds :: !(Map.Map Span Text)
  {-| The methods this module's declarations provide, by owner: its impls'
      methods and the trait defaults they inherit, and its traits' members. -}
  , moduleMethods :: ![(NominalId, Text, Scheme, Span)]
  {-| The types chosen for parameters bounded by a trait with a static
      member, by the span of the reference that chose them. -}
  , moduleSelections :: !(Map.Map Span [Type])
  {-| How each `[]` on a type implementing `Std.Index` builds its key. -}
  , moduleSubscripts :: !(Map.Map Span SubscriptKey)
  {-| The module's records and sums formed with its imports in scope, which
      native lowering lays them out from. Built only when asked for. -}
  , moduleShapes :: ~DeclaredShapes
  , moduleOwners :: !(Map.Map Span OwnerSelection)
  , moduleProviders :: !(Map.Map Span ProviderSelection)
  , moduleDynamicWidenings :: ~[(Span, NominalId, Type)]
  {-| The uses that move a value needing drop, which the settled syntax
      marks so each engine stops owning the value where it moved. -}
  , moduleMoves :: !(Set Span)
  }
  deriving stock (Eq, Show)

checkTypesDetailed :: ImportTypes -> Set Span -> Module -> (ModuleTypes, [Diagnostic])
checkTypesDetailed imported writable moduleValue =
  let (entries, schemes, kinds, methods, selections, owners, providers, widenings, subscripts, (moves, owned), diagnostics) = Check.checkModuleDetailed imported writable moduleValue
   in ( ModuleTypes
          { moduleTypeInfo = typeInfoFor moduleValue entries
          , moduleSchemes = schemes
          , moduleIntegerKinds = Map.fromList kinds <> Map.fromSet (const ownedBinderKind) owned
          , moduleMethods = methods
          , moduleSelections = Map.fromList selections
          , moduleSubscripts = Map.fromList subscripts
          , moduleShapes = declaredShapesWith imported moduleValue
          , moduleOwners = Map.fromList owners
          , moduleProviders = Map.fromList providers
          , moduleDynamicWidenings = widenings
          , moduleMoves = moves
          }
      , diagnostics
      )

checkTypesWith :: ImportTypes -> Module -> (TypeInfo, [Diagnostic])
checkTypesWith imported moduleValue =
  let (entries, diagnostics) = Check.checkModuleWith imported (writableIn moduleValue) moduleValue
   in (typeInfoFor moduleValue entries, diagnostics)

{-| The type of the widest expression the checker typed inside a region of the
    source. Tooling uses it to answer "what is this?" for a span it knows only
    approximately, such as one line of an interactive entry. -}
widestWithin :: Int -> Int -> TypeInfo -> Maybe Type
widestWithin start end (TypeInfo entries _) = snd <$> Map.foldlWithKey' wider Nothing candidates
 where
  -- Keys are ordered by where an expression starts, so only those starting
  -- inside the region are visited.
  candidates = Map.takeWhileAntitone ((<= end) . fst) (Map.dropWhileAntitone ((< start) . fst) entries)
  -- The widest contained span; the first in key order among equal widths.
  wider best key@(from, to) found
    | to > end = best
    | otherwise = case best of
        Just ((bestFrom, bestTo), _) | bestTo - bestFrom >= to - from -> best
        _ -> Just (key, found)

{-| The type recorded for the expression occupying exactly these offsets. -}
typeAtOffsets :: Int -> Int -> TypeInfo -> Maybe Type
typeAtOffsets start end (TypeInfo entries _) = Map.lookup (start, end) entries

{-| The type of the smallest expression covering this offset.

    What a reader points at is the innermost thing there — hovering `text` in
    `text.length()` asks about `text`, not about the call that contains it, and
    not about the function that contains that. -}
narrowestAt :: Int -> TypeInfo -> Maybe Type
narrowestAt offset info = snd <$> narrowestSpanAt offset info

{-| The smallest expression covering this offset, with the span it occupies. -}
narrowestSpanAt :: Int -> TypeInfo -> Maybe ((Int, Int), Type)
narrowestSpanAt offset (TypeInfo entries _) = Map.foldlWithKey' narrower Nothing entries
 where
  -- One pass keeping the shortest covering span; the first of equal widths,
  -- in key order, wins.
  narrower best key@(from, to) found
    | from > offset || offset > to = best
    | otherwise = case best of
        Just ((bestFrom, bestTo), _) | bestTo - bestFrom <= to - from -> best
        _ -> Just (key, found)

{-| The type recorded for the expression occupying exactly this span. -}
typeAt :: TypeInfo -> Span -> Maybe Type
typeAt (TypeInfo _ entries) spanValue = Map.lookup spanValue entries

{-| Offset queries describe authored text in this module's snapshot only. -}
{-| The types derive templates' own expressions were checked with, which the
    checked module's info has no entry for: its generated copies carry
    generated spans. -}
deriveDefinitionTypes :: ImportTypes -> Module -> TypeInfo
deriveDefinitionTypes imported moduleValue =
  typeInfoFor moduleValue (Check.checkDeriveDefinitionTypes imported (writableIn moduleValue) moduleValue)

{-| The first info, with the second's answers for what the first never typed. -}
overlayTypes :: TypeInfo -> TypeInfo -> TypeInfo
overlayTypes (TypeInfo offsets spans) (TypeInfo extraOffsets extraSpans) =
  TypeInfo (Map.union offsets extraOffsets) (Map.union spans extraSpans)

typeInfoFor :: Module -> [(Span, Type)] -> TypeInfo
typeInfoFor moduleValue entries = TypeInfo authored (Map.fromList entries)
 where
  anchor = locatedSpan (moduleName moduleValue)
  authored = Map.fromList
    [ ((unOffset (spanStart location), unOffset (spanEnd location)), found)
    | (location, found) <- entries
    , sameSpanSource anchor location
    , spanOrigin location == Nothing
    ]

{-| A module's records and its nameable sums, as `declaredRecords` and
    `declaredSums` give them. -}
type DeclaredShapes =
  ( Map NominalId ([Text], [(Text, Type)])
  , Map NominalId ([Text], [(Text, [Type], Maybe [Text])]) )

{-| The same, with the module's imports declared first, as checking declares
    them: a field naming an imported type or alias is formed as the checker
    formed it, where `declaredRecords` alone could not see it. -}
declaredShapesWith :: ImportTypes -> Module -> DeclaredShapes
declaredShapesWith imported moduleValue = evalChecker $ do
  dependency <- collectImportedDeclared imported
  declared <- collectDeclaredFrom dependency (locatedValue (moduleName moduleValue)) (moduleDeclarations moduleValue)
  pure (recordsOf declared, sumsOf declared)

{-| Each record the module declares, with its type parameters and its fields
    in declaration order, formed the way checking forms them. The native
    lowerer lays records out from this rather than reading type syntax. -}
declaredRecords :: Module -> Map NominalId ([Text], [(Text, Type)])
declaredRecords moduleValue = evalChecker $
  recordsOf <$> collectDeclared (locatedValue (moduleName moduleValue)) (moduleDeclarations moduleValue)

recordsOf :: DeclaredTypes -> Map NominalId ([Text], [(Text, Type)])
recordsOf declared =
  Map.mapWithKey (\identity fields -> (Map.findWithDefault [] identity (declaredParams declared), fields))
    (declaredFields declared)

{-| Each sum the module can name, its own and the built-in Option and Result:
    its type parameters and its variants in declaration order, each with its
    payload types and, for a record variant, its field names. -}
declaredSums :: Module -> Map NominalId ([Text], [(Text, [Type], Maybe [Text])])
declaredSums moduleValue = evalChecker $
  sumsOf <$> collectDeclared (locatedValue (moduleName moduleValue)) (moduleDeclarations moduleValue)

sumsOf :: DeclaredTypes -> Map NominalId ([Text], [(Text, [Type], Maybe [Text])])
sumsOf declared =
  let variantOf owner name = case Map.lookup (owner, name) (declaredOwnedVariants declared) of
        Just (_, params, payload) -> Just (params, (name, payload, Map.lookup (owner, name) (declaredVariantFields declared)))
        Nothing -> Nothing
      sumOf owner names = case traverse (variantOf owner) names of
        Just found@((params, _) : _) -> Just (params, map snd found)
        Just [] -> Just ([], [])
        Nothing -> Nothing
   in Map.mapMaybeWithKey sumOf (declaredOwners declared)
