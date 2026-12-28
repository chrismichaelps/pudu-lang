{-| @Lifecycle.Collect — module lifecycle table and rules E3107–E3111 -}
module Pudu.Lifecycle.Collect
  ( Exports
  , Say
  , collectWith
  , lifecycleTable
  , exportedNames
  ) where

import Control.Monad (foldM, when)
import Data.Functor.Identity (runIdentity)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust, isNothing)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName, moduleNameText)
import Pudu.Frontend.Syntax.Print (printType)
import Pudu.Frontend.Syntax.Tree
  ( Attribute (..)
  , Declaration (..)
  , FieldDeclaration (..)
  , Foreign (..)
  , ForeignFunction (..)
  , Function (..)
  , Impl (..)
  , Literal (..)
  , Macro (..)
  , Template (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , Variant (..)
  , Visibility (..)
  )
import Pudu.Lifecycle.Constants
  ( lifecycleAttributes
  , lifecycleConflict
  , lifecycleOnPrivate
  , lifecycleOrder
  , lifecycleReplacement
  , lifecycleVersion
  )
import Pudu.Lifecycle.Value
import Pudu.Package.Version (Version, parseVersion, renderVersion)
import Pudu.Source (Span, spanCovers, spanOrigin)

{-| Exported top-level names per module name. -}
type Exports = Map Text (Set Text)

{-| Lifecycle attributes read from one declaration or member. -}
data Written = Written
  { writtenLifecycle :: !Lifecycle
  , writtenReplacement :: !(Maybe (Located Text))
  , writtenFirst :: !(Maybe Span)
  , writtenNames :: !(Set Text)
  }

{-| One table entry with its written replacement path. -}
data Entry = Entry
  { entryKey :: !LifecycleKey
  , entryPath :: !Text
  , entryLifecycle :: !Lifecycle
  , entryReplacement :: !(Maybe (Located Text))
  }

{-| Visibility, key, attributes and members of one declaration. -}
data Shape = Shape
  { shapeVisibility :: !Visibility
  , shapeKey :: !LifecycleKey
  , shapeName :: !Text
  , shapeAttributes :: ![Located Attribute]
  , shapeMembers :: ![(Text, [Located Attribute])]
  , shapeSinceOnly :: !Bool
  }

{-| Diagnostic sink: code, span, message, help. -}
type Say m = Text -> Span -> Text -> Maybe Text -> m ()

{-| Lifecycle table of a module, without diagnostics. -}
lifecycleTable :: ModuleName -> [Located Attribute] -> [Located Declaration] -> Map LifecycleKey Lifecycle
lifecycleTable home header declarations =
  runIdentity (collectWith (\_ _ _ _ -> pure ()) home Map.empty header declarations)

collectWith :: Monad m => Say m -> ModuleName -> Exports -> [Located Attribute] -> [Located Declaration] -> m (Map LifecycleKey Lifecycle)
collectWith say home exports header declarations = do
  headerWritten <- written say header
  let headerLifecycle = (writtenLifecycle headerWritten){lifecycleUseInstead = Nothing}
  entries <- concat <$> mapM (shaped say headerLifecycle) (concatMap (shapeOf home) declarations)
  let table = Map.fromList [(entryKey entry, entryLifecycle entry) | entry <- entries, not (isUnannotated (entryLifecycle entry))]
      byPath = Map.fromList [(entryPath entry, entryLifecycle entry) | entry <- entries]
  mapM_ (replacement say (moduleNameText home) exports byPath) entries
  pure table

{-| Exported top-level names of a module. -}
exportedNames :: ModuleName -> [Located Declaration] -> Set Text
exportedNames home declarations = Set.fromList
  [ shapeName shape
  | shape <- concatMap (shapeOf home) declarations
  , shapeVisibility shape == Exported
  , TopKey _ <- [shapeKey shape]
  ]

-- Shape of a declaration; none for kinds without lifecycle.
shapeOf :: ModuleName -> Located Declaration -> [Shape]
shapeOf home (Located declared declaration) = case declaration of
  BindingDeclaration visibility _ (Located _ name) _ _ attributes -> [top visibility name attributes [] False]
  FunctionDeclaration value ->
    [top (functionVisibility value) (locatedValue (functionName value)) (functionAttributes value) [] False]
  TypeDeclaration value ->
    let name = locatedValue (typeName value)
     in [top (typeVisibility value) name (lifecycleOf (typeAttributes value)) (map ownMarks (members (typeDefinition value))) False]
  TraitDeclaration value ->
    [top (traitVisibility value) (locatedValue (traitName value)) (traitAttributes value) (functions (traitMembers value)) False]
  MacroDeclaration value -> [top (macroVisibility value) (locatedValue (macroName value)) (macroAttributes value) [] False]
  TemplateDeclaration value ->
    [top (templateVisibility value) (locatedValue (templateName value)) (templateAttributes value) [] False]
  ForeignDeclaration value ->
    top (foreignVisibility value) (locatedValue (foreignLibrary value)) (foreignAttributes value) [] False
      : [ top (foreignVisibility value) name [] [] False
        | name <- map (locatedValue . foreignName . locatedValue) (foreignFunctions value)
            <> map locatedValue (foreignTypes value)
        ]
  ImplDeclaration value ->
    let trait = printType home (implTrait value)
        target = printType home (implTarget value)
     in [ Shape Exported (ImplKey trait target) (trait <> " for " <> target) (implAttributes value)
            (functions (implFunctions value)) True ]
  _ -> []
 where
  -- A type made from another one copies its members with what is written on
  -- them. A lifecycle mark speaks for the declaration it was written in.
  ownMarks (name, attributes) = (name, filter (writtenHere . locatedSpan) attributes)
  writtenHere at = spanCovers declared at || (isJust (spanOrigin at) && spanOrigin at == spanOrigin declared)
  top visibility name attributes memberList sinceOnly =
    Shape visibility (TopKey name) name attributes memberList sinceOnly
  functions found = [(locatedValue (functionName value), functionAttributes value) | Located _ value <- found]
  members (Located _ definition) = case definition of
    RecordDefinition fields -> map field fields
    SumDefinition variants -> [(locatedValue (variantName value), variantAttributes value) | Located _ value <- variants]
    _ -> []
  field (Located _ value) = (locatedValue (fieldName value), fieldAttributes value)

-- Entries of one declaration and its members.
shaped :: Monad m => Say m -> Lifecycle -> Shape -> m [Entry]
shaped say headerLifecycle shape = do
  own <- written say (shapeAttributes shape)
  refusePrivate say (shapeVisibility shape) own
  when (shapeSinceOnly shape) (refuseBeyondSince say own)
  declared <- underParent say headerLifecycle own
  memberEntries <- mapM (member declared) (shapeMembers shape)
  pure (Entry (shapeKey shape) (shapeName shape) declared (writtenReplacement own) : memberEntries)
 where
  member parent (name, attributes) = do
    own <- written say (lifecycleOf attributes)
    refusePrivate say (shapeVisibility shape) own
    effective <- underParent say parent own
    pure (Entry (memberKey name) (shapeName shape <> "." <> name) effective (writtenReplacement own))
  memberKey name = case shapeKey shape of
    TopKey owner -> MemberKey owner name
    ImplKey trait target -> MemberKey (trait <> " for " <> target) name
    MemberKey owner _ -> MemberKey owner name

-- Effective lifecycle under a parent; E3108, E3109 on inheritance conflicts.
underParent :: Monad m => Say m -> Lifecycle -> Written -> m Lifecycle
underParent say parent own = do
  let here = writtenLifecycle own
      at = writtenFirst own
  case (at, lifecycleSince parent, lifecycleSince here) of
    (Just span', Just above, Just mine) | mine < above ->
      say lifecycleOrder span' ("since " <> renderVersion mine <> " is before its parent's since " <> renderVersion above)
        (Just "a member cannot exist before the declaration that holds it")
    _ -> pure ()
  case (at, lifecycleStability parent, lifecycleStability here) of
    (Just span', Unstable feature, Stabilized _) ->
      say lifecycleConflict span' ("@stabilized under a parent unstable behind \"" <> feature <> "\"")
        (Just "stabilize the parent first; a member is never more stable than what holds it")
    _ -> pure ()
  case (at, lifecycleDeprecation parent, lifecycleDeprecation here) of
    (Just span', Just above, Just mine) | deprecatedIn mine > deprecatedIn above ->
      say lifecycleOrder span' ("deprecated in " <> renderVersion (deprecatedIn mine) <> " after its parent's deprecation in "
        <> renderVersion (deprecatedIn above)) (Just "a member's own deprecation may come earlier, never later")
    _ -> pure ()
  pure (inherit parent here)

refusePrivate :: Monad m => Say m -> Visibility -> Written -> m ()
refusePrivate say visibility own = case (visibility, writtenFirst own) of
  (Private, Just at) ->
    say lifecycleOnPrivate at "lifecycle describes exported API"
      (Just "remove it or export the declaration")
  _ -> pure ()

refuseBeyondSince :: Monad m => Say m -> Written -> m ()
refuseBeyondSince say own = case (writtenFirst own, Set.toList (Set.delete "since" (writtenNames own))) of
  (Just at, name : _) ->
    say lifecycleOnPrivate at ("@" <> name <> " does not apply to an implementation")
      (Just "an implementation takes @since only; mark the trait or the type instead")
  _ -> pure ()

-- E3111 for a replacement path that names no exported, current declaration.
replacement :: Monad m => Say m -> Text -> Exports -> Map Text Lifecycle -> Entry -> m ()
replacement say home exports byPath entry = case entryReplacement entry of
  Nothing -> pure ()
  Just (Located at path) -> do
    let (qualifier, name) = Text.breakOnEnd "." path
        owner = Text.dropEnd 1 qualifier
        known = maybe False (Set.member name) (Map.lookup owner exports)
        local = if owner == home then Map.lookup name byPath else Nothing
    if Text.null owner || not known
      then say lifecycleReplacement at ("@use_instead(\"" <> path <> "\") names nothing an exported declaration provides")
        (Just "name an exported declaration as Module.name")
      else if owner == home && name == entryPath entry
        then say lifecycleReplacement at "@use_instead names the declaration itself"
          (Just "name the declaration that replaces this one")
        else case local of
          Just target | isJust (lifecycleDeprecation target) || lessStable target ->
            say lifecycleReplacement at ("@use_instead(\"" <> path <> "\") names a deprecated or unstable declaration")
              (Just "name a stable, current replacement")
          _ -> pure ()
 where
  -- Unstable target under a feature the replaced declaration does not hold.
  lessStable target = case (lifecycleStability target, lifecycleStability (entryLifecycle entry)) of
    (Unstable wanted, Unstable held) -> wanted /= held
    (Unstable _, _) -> True
    _ -> False

lifecycleOf :: [Located Attribute] -> [Located Attribute]
lifecycleOf = filter (\(Located _ attribute) -> Set.member (locatedValue (attributeName attribute)) lifecycleAttributes)

-- Lifecycle attributes of one declaration, with E3107–E3109 on its own.
written :: Monad m => Say m -> [Located Attribute] -> m Written
written say attributes = do
  read' <- foldM step (Written unannotated Nothing Nothing Set.empty) (lifecycleOf attributes)
  ownRules say read'
  pure read'
 where
  step acc (Located at attribute) = do
    let name = locatedValue (attributeName attribute)
    when (Set.member name (writtenNames acc)) $
      say lifecycleConflict at ("@" <> name <> " is written twice") (Just "write each lifecycle attribute once")
    let marked = acc{writtenNames = Set.insert name (writtenNames acc), writtenFirst = Just (maybe at id (writtenFirst acc))}
    case Map.lookup name readers of
      Just reader -> reader say at (attributeArguments attribute) marked
      Nothing -> pure marked

ownRules :: Monad m => Say m -> Written -> m ()
ownRules say own = case writtenFirst own of
  Nothing -> pure ()
  Just at -> do
    let names = writtenNames own
        here = writtenLifecycle own
    when (Set.member "unstable" names && Set.member "stabilized" names) $
      say lifecycleConflict at "@stabilized contradicts @unstable on the same declaration"
        (Just "keep @unstable until the feature stabilizes, then replace it with @stabilized")
    when (Set.member "use_instead" names && isNothing (lifecycleDeprecation here)) $
      say lifecycleConflict at "@use_instead without @deprecated"
        (Just "a replacement is named for a deprecated declaration; add @deprecated(version, note)")
    case (lifecycleSince here, lifecycleDeprecation here) of
      (Just since, Just deprecation) | deprecatedIn deprecation < since ->
        say lifecycleOrder at ("deprecated in " <> renderVersion (deprecatedIn deprecation) <> " before its since "
          <> renderVersion since) (Just "a declaration is deprecated in or after the release that introduced it")
      _ -> pure ()
    case (lifecycleSince here, lifecycleStability here) of
      (Just since, Stabilized version) | version <= since ->
        say lifecycleOrder at ("stabilized in " <> renderVersion version <> " but since " <> renderVersion since)
          (Just "a declaration stabilizes in a release after the one that introduced it")
      _ -> pure ()

{-| Reader per lifecycle attribute name. Argument kinds are checked by E3105. -}
readers :: Monad m => Map Text (Say m -> Span -> [Located Literal] -> Written -> m Written)
readers = Map.fromList
  [ ("since", versioned (\version lifecycle -> lifecycle{lifecycleSince = Just version}))
  , ("stabilized", versioned (\version lifecycle -> lifecycle{lifecycleStability = Stabilized version}))
  , ("unstable", texts (\arguments lifecycle -> case arguments of
      [feature] -> lifecycle{lifecycleStability = Unstable feature}
      _ -> lifecycle))
  , ("deprecated", deprecated)
  , ("use_instead", \_ _ arguments acc -> case arguments of
      [Located at (StringValue path)] -> pure acc
        { writtenReplacement = Just (Located at path)
        , writtenLifecycle = (writtenLifecycle acc){lifecycleUseInstead = Just path}
        }
      _ -> pure acc)
  ]
 where
  versioned apply say _ arguments acc = case arguments of
    [Located at (StringValue raw)] -> do
      found <- releaseVersion say at raw
      pure (maybe acc (\parsed -> acc{writtenLifecycle = apply parsed (writtenLifecycle acc)}) found)
    _ -> pure acc
  texts apply _ _ arguments acc =
    pure acc{writtenLifecycle = apply [text | Located _ (StringValue text) <- arguments] (writtenLifecycle acc)}
  deprecated say _ arguments acc = case arguments of
    [Located at (StringValue raw), Located _ (StringValue note)] -> do
      found <- releaseVersion say at raw
      pure (maybe acc (\parsed -> acc{writtenLifecycle = (writtenLifecycle acc){lifecycleDeprecation = Just (Deprecation parsed note)}}) found)
    _ -> pure acc

releaseVersion :: Monad m => Say m -> Span -> Text -> m (Maybe Version)
releaseVersion say at raw = case parseVersion raw of
  Right parsed | Text.all (\c -> c /= '-') raw -> pure (Just parsed)
  _ -> do
    say lifecycleVersion at ("\"" <> raw <> "\" is not a release version")
      (Just "write MAJOR.MINOR.PATCH, like \"0.1.4\"")
    pure Nothing
