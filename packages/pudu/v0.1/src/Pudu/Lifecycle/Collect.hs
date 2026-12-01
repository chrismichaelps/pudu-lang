{-| @Lifecycle.Collect — reads the lifecycle attributes of one module and
    folds them from the module header through declarations to members.

    The result is sparse: only declarations that carry or inherit lifecycle
    appear. Every rule a declaration alone can break is reported here
    (E3107–E3111); use sites are judged elsewhere. -}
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
  , Function (..)
  , Impl (..)
  , Literal (..)
  , Macro (..)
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
import Pudu.Source (Span)

{-| The exported top-level names of every module a replacement path may name,
    keyed by module name. -}
type Exports = Map Text (Set Text)

{-| The lifecycle attributes written on one declaration or member, read. -}
data Written = Written
  { writtenLifecycle :: !Lifecycle
  , writtenReplacement :: !(Maybe (Located Text))
  , writtenFirst :: !(Maybe Span)
  , writtenNames :: !(Set Text)
  }

{-| One entry of the module, before replacement paths are checked. -}
data Entry = Entry
  { entryKey :: !LifecycleKey
  , entryPath :: !Text
  , entryLifecycle :: !Lifecycle
  , entryReplacement :: !(Maybe (Located Text))
  }

{-| How one declaration kind exposes its lifecycle: its visibility, its key,
    the attributes written on it, and its members with theirs. -}
data Shape = Shape
  { shapeVisibility :: !Visibility
  , shapeKey :: !LifecycleKey
  , shapeName :: !Text
  , shapeAttributes :: ![Located Attribute]
  , shapeMembers :: ![(Text, [Located Attribute])]
  , shapeSinceOnly :: !Bool
  }

{-| How a rule is reported: the checker's `report` while checking the module
    that writes the attributes, nothing when reading a loaded module's. -}
type Say m = Text -> Span -> Text -> Maybe Text -> m ()

{-| The effective lifecycle a module's own declarations carry, read without
    judging them: that module's checking already did. -}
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

{-| The top-level names a module exports, as a replacement path may name them. -}
exportedNames :: ModuleName -> [Located Declaration] -> Set Text
exportedNames home declarations = Set.fromList
  [ shapeName shape
  | shape <- concatMap (shapeOf home) declarations
  , shapeVisibility shape == Exported
  , TopKey _ <- [shapeKey shape]
  ]

-- Each declaration kind's shape; kinds that carry no lifecycle have none.
shapeOf :: ModuleName -> Located Declaration -> [Shape]
shapeOf home (Located _ declaration) = case declaration of
  BindingDeclaration visibility _ (Located _ name) _ _ attributes -> [top visibility name attributes [] False]
  FunctionDeclaration value ->
    [top (functionVisibility value) (locatedValue (functionName value)) (functionAttributes value) [] False]
  TypeDeclaration value ->
    let name = locatedValue (typeName value)
     in [top (typeVisibility value) name (lifecycleOf (typeAttributes value)) (members (typeDefinition value)) False]
  TraitDeclaration value ->
    [top (traitVisibility value) (locatedValue (traitName value)) (traitAttributes value) (functions (traitMembers value)) False]
  MacroDeclaration value -> [top (macroVisibility value) (locatedValue (macroName value)) (macroAttributes value) [] False]
  ForeignDeclaration value ->
    [top (foreignVisibility value) (locatedValue (foreignLibrary value)) (foreignAttributes value) [] False]
  ImplDeclaration value ->
    let trait = printType home (implTrait value)
        target = printType home (implTarget value)
     in [ Shape Exported (ImplKey trait target) (trait <> " for " <> target) (implAttributes value)
            (functions (implFunctions value)) True ]
  _ -> []
 where
  top visibility name attributes memberList sinceOnly =
    Shape visibility (TopKey name) name attributes memberList sinceOnly
  functions found = [(locatedValue (functionName value), functionAttributes value) | Located _ value <- found]
  members (Located _ definition) = case definition of
    RecordDefinition fields -> map field fields
    SumDefinition variants -> [(locatedValue (variantName value), variantAttributes value) | Located _ value <- variants]
    _ -> []
  field (Located _ value) = (locatedValue (fieldName value), fieldAttributes value)

-- One declaration and its members, each folded under its parent.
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

-- The effective lifecycle under a parent, refusing what inheritance forbids.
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

-- A replacement path must name another exported, current declaration.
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
  -- A replacement may share the replaced declaration's feature, never add one.
  lessStable target = case (lifecycleStability target, lifecycleStability (entryLifecycle entry)) of
    (Unstable wanted, Unstable held) -> wanted /= held
    (Unstable _, _) -> True
    _ -> False

lifecycleOf :: [Located Attribute] -> [Located Attribute]
lifecycleOf = filter (\(Located _ attribute) -> Set.member (locatedValue (attributeName attribute)) lifecycleAttributes)

-- Reads every lifecycle attribute of one declaration, then its own rules.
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

{-| Each lifecycle attribute's reader, keyed by its name. Arity and literal
    kinds were checked with the attribute's declaration, so a reader only
    parses what the arguments mean. -}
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
