{-| @Package.Solve — one version of each package, chosen for the whole program

    A dependency graph names each package by what it accepts: a requirement on
    registry releases, a repository at a revision, or a directory. The solver
    picks one release per package that every requirement on it accepts,
    preferring what the lock already chose and otherwise the newest, and tries
    older candidates when a newer one's own requirements cannot be met. When a
    choice fails, the next one changed is the latest that took part in the
    failure, so packages unrelated to a conflict add nothing to its cost. A
    yanked release is chosen only when the lock already holds it; a recent
    release only when the lock holds it or the project's own requirement names it
    exactly.

    What a registry holds is asked through `Registry`, so the solver neither
    knows nor cares whether the answer came over the network or from the
    cache. -}
module Pudu.Package.Solve
  ( Registry (..)
  , ReleaseInfo (..)
  , noRegistry
  , Want (..)
  , Node (..)
  , NodeSource (..)
  , Preference (..)
  , solve
  ) where

import Control.Exception (finally)
import Control.Monad (forM_, mfilter)
import Data.Bifunctor (bimap)
import Data.List (partition, sortBy)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Ord (Down (..), comparing)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Package.Concurrent (await, begin, newAsking, stop)
import Pudu.Package.Identity (PackageId, parsePackageId, renderPackageId)
import Pudu.Package.Version
  ( Bound (..)
  , Requirement (..)
  , Version
  , parseRequirement
  , parseVersion
  , renderRequirement
  , renderVersion
  , satisfies
  )

{-| One published release, as a registry describes it. -}
data ReleaseInfo = ReleaseInfo
  { releaseVersion :: !Version
  , releaseChecksum :: !Text
  , releaseDependencies :: ![(Text, Text)]
  , releaseRoot :: !Text
  , releaseDirectory :: !FilePath
  -- ^ Where the package is in its repository, empty at the top.
  , releaseYanked :: !Bool
  , releaseRecent :: !Bool
  -- ^ Published more recently than the minimum release age.
  , releaseProblem :: !(Maybe Text)
  -- ^ Why the release cannot be installed, when it cannot.
  }
  deriving stock (Eq, Show)

{-| What the installer asks of a registry: the releases of a package, and a
    release's files in the cache, by its commit and its directory. -}
data Registry = Registry
  { registryUrl :: !Text
  , registryReleases :: PackageId -> IO (Either Text [ReleaseInfo])
  , registryLocked :: PackageId -> IO (Maybe ReleaseInfo)
  -- ^ The release the lock names, when it can be had without the list.
  , registryFetch :: PackageId -> Text -> FilePath -> IO (Either Text FilePath)
  }

noRegistry :: Registry
noRegistry =
  Registry
    { registryUrl = ""
    , registryReleases = \package -> pure (Left (unconfigured package))
    , registryLocked = const (pure Nothing)
    , registryFetch = \package _ _ -> pure (Left (unconfigured package))
    }
 where
  unconfigured package = renderPackageId package <> " is a registry package, and no registry is configured"

{-| What one requester asks for. -}
data Want
  = WantRelease !Text
  | WantFixed !NodeSource !Text !Text ![(Text, Want)]
  deriving stock (Eq, Show)

{-| Where a chosen package's content comes from. -}
data NodeSource
  = FromRegistry !Text !Text !FilePath
  | FromGit !Text !Text !FilePath
  | FromPath !FilePath
  deriving stock (Eq, Show)

{-| A chosen package. -}
data Node = Node
  { nodeId :: !PackageId
  , nodeVersion :: !Text
  , nodeSource :: !NodeSource
  , nodeRoot :: !Text
  , nodeDependencies :: ![PackageId]
  }
  deriving stock (Eq, Show)

{-| What the lock chose before, and which packages to choose afresh. -}
data Preference = Preference
  { preferredVersions :: !(Map.Map PackageId Text)
  , refreshed :: !(PackageId -> Bool)
  }

{-| Who asked for a package: the text a message names, and the package whose
    chosen release asked, when it was one. -}
data Asker = Asker
  { askerText :: !Text
  , askerPackage :: !(Maybe PackageId)
  }

{-| Why no answer was found, and the packages whose choices took part. A
    package outside `failureInvolves` cannot repair it by changing release. -}
data Failure = Failure
  { failureText :: !Text
  , failureInvolves :: !(Set.Set PackageId)
  }

{-| The chosen packages, or the requirements that cannot all be met.

    A fixed want — a repository or a directory — arrives as one package with its
    own dependencies already read, because fetching one does not depend on
    what else is chosen. Fixed wants are taken before every release is chosen,
    so a package held by one is never first chosen from the registry.

    The releases of every package a choice asks for are requested at once and
    awaited in a fixed order, so the answer does not depend on which arrives
    first. Requests still running when the answer is known are stopped. -}
solve :: Registry -> Preference -> [(Text, PackageId, Want)] -> IO (Either Text [Node])
solve registry preference roots = do
  askLocked <- newAsking (registryLocked registry)
  askReleases <- newAsking (registryReleases registry)
  let lockedVersion package
        | refreshed preference package = Nothing
        | otherwise = Map.lookup package (preferredVersions preference)
      expect requests = forM_ requests $ \(_, package, want) -> case want of
        WantRelease _ -> if lockedVersion package == Nothing then begin askReleases package else begin askLocked package
        WantFixed{} -> pure ()
      go chosen _ [] = pure (Right chosen)
      go chosen asked ((who, package, want) : rest) = case want of
        WantFixed source version root dependencies -> case Map.lookup package chosen of
          Just node
            | nodeSource node == source -> go chosen asked rest
            | otherwise ->
                refuse
                  ( renderPackageId package <> " is asked for from two places: " <> describe (nodeSource node)
                      <> " and " <> describe source <> " (by " <> askerText who <> ")"
                  )
                  (Set.insert package (askersOf who (Map.findWithDefault [] package asked)))
          Nothing -> do
            let node = Node package version source root [dependency | (_, dependency, _) <- childWants]
                childWants = [(Asker (renderPackageId package) (Just package), dependency, w) | (name, w) <- dependencies, Right dependency <- [parsePackageId name]]
            expect childWants
            go (Map.insert package node chosen) asked (fixedFirst (rest <> childWants))
        WantRelease text -> case parseRequirement text of
          Left problem -> refuse (askerText who <> " asks for " <> renderPackageId package <> " " <> text <> ": " <> problem) (askersOf who [])
          Right requirement -> do
            let everyone = (who, requirement) : Map.findWithDefault [] package asked
                asked' = Map.insert package everyone asked
                involved = askersOf who everyone
            case Map.lookup package chosen of
              Just node -> case parseVersion (nodeVersion node) of
                Right v | satisfies requirement v -> go chosen asked' rest
                _ -> refuse (conflict package everyone) (Set.insert package involved)
              Nothing -> choose package (Choice chosen asked' rest everyone involved)
      choose package choice = do
        held <- case lockedVersion package of
          Nothing -> pure Nothing
          Just version -> do
            answer <- await askLocked package
            pure (mfilter (\r -> renderVersion (releaseVersion r) == version && fits choice r && releaseProblem r == Nothing) answer)
        case held of
          Nothing -> fromList package choice (const True) Nothing
          Just release -> do
            outcome <- attempt package release choice
            case outcome of
              Left failure
                | package `Set.member` failureInvolves failure ->
                    fromList package choice ((/= releaseVersion release) . releaseVersion) (Just failure)
              _ -> pure outcome
      fromList package choice wanted earlier = do
        listed <- await askReleases package
        case listed of
          Left problem ->
            pure (Left (exhausted package (choiceInvolves choice) (maybe (Failure problem Set.empty) (alsoFailed package problem) earlier)))
          Right releases -> do
            let locked = lockedVersion package
                isLocked r = Just (renderVersion (releaseVersion r)) == locked
                -- Only the project may name a recent release: its requirements
                -- are all known here, and a package may not admit one for it.
                named r = or [Exactly (releaseVersion r) `elem` requirementBounds req | (Asker _ Nothing, req) <- choiceAsked choice]
                fitting = filter (\r -> fits choice r && (not (releaseYanked r) || isLocked r)) releases
                (unusable, usable) = partition ((/= Nothing) . releaseProblem) fitting
                (early, ready) = partition (\r -> releaseRecent r && not (isLocked r) && not (named r)) usable
                ordered = sortBy (comparing (\r -> (not (isLocked r), Down (releaseVersion r)))) (filter wanted ready)
                unmet = conflict package (choiceAsked choice) <> available releases <> unusableText package unusable
                withheld failure = failure{failureText = failureText failure <> tooRecent package early}
            inTurn package choice withheld (fromMaybe (Failure unmet Set.empty) earlier) ordered
      -- Each release in turn, until one leads to an answer or fails for a
      -- reason that this package has no part in.
      inTurn package choice withheld failure [] = pure (Left (exhausted package (choiceInvolves choice) (withheld failure)))
      inTurn package choice withheld failure (release : others) = do
        outcome <- attempt package release choice
        case outcome of
          Left next
            | package `Set.member` failureInvolves next ->
                inTurn package choice withheld next{failureInvolves = Set.union (failureInvolves failure) (failureInvolves next)} others
          _ -> pure outcome
      attempt package release choice = do
        let who = Asker (renderPackageId package <> " " <> renderVersion (releaseVersion release)) (Just package)
            childWants = [(who, dependency, WantRelease req) | (name, req) <- releaseDependencies release, Right dependency <- [parsePackageId name]]
            node =
              Node package (renderVersion (releaseVersion release))
                (FromRegistry (registryUrl registry) (releaseChecksum release) (releaseDirectory release))
                (releaseRoot release)
                [dependency | (_, dependency, _) <- childWants]
        expect childWants
        go (Map.insert package node (choiceChosen choice)) (choiceRequirements choice) (choiceRest choice <> childWants)
      wants = [(Asker who Nothing, package, want) | (who, package, want) <- roots]
  result <- (expect wants >> go Map.empty Map.empty (fixedFirst wants)) `finally` (stop askLocked >> stop askReleases)
  pure (bimap failureText Map.elems result)
 where
  -- Every release of a package failed: whoever took part in any of those
  -- failures, or asked for the package, took part in this one.
  exhausted package involved failure =
    failure{failureInvolves = Set.delete package (Set.union involved (failureInvolves failure))}
  alsoFailed package problem failure =
    failure{failureText = failureText failure <> "\n  " <> renderPackageId package <> ": " <> problem}
  fixedFirst queue = let (fixed, open) = partition isFixed queue in fixed <> open
  isFixed (_, _, want) = case want of
    WantFixed{} -> True
    WantRelease _ -> False
  refuse text involved = pure (Left (Failure text involved))
  askersOf who everyone = Set.fromList [p | Just p <- askerPackage who : map (askerPackage . fst) everyone]
  fits choice r = all (\(_, req) -> satisfies req (releaseVersion r)) (choiceAsked choice)

{-| Everything known when a release of one package is to be chosen. -}
data Choice = Choice
  { choiceChosen :: !(Map.Map PackageId Node)
  , choiceRequirements :: !(Map.Map PackageId [(Asker, Requirement)])
  , choiceRest :: ![(Asker, PackageId, Want)]
  , choiceAsked :: ![(Asker, Requirement)]
  , choiceInvolves :: !(Set.Set PackageId)
  }

describe :: NodeSource -> Text
describe source = case source of
  FromRegistry url _ _ -> "the registry at " <> url
  FromGit url commit _ -> url <> " at " <> Text.take 12 commit
  FromPath path -> Text.pack path

conflict :: PackageId -> [(Asker, Requirement)] -> Text
conflict package everyone =
  "no release of " <> renderPackageId package <> " satisfies every requirement on it:\n"
    <> Text.unlines ["  " <> renderRequirement req <> " asked by " <> askerText who | (who, req) <- reverse everyone]

tooRecent :: PackageId -> [ReleaseInfo] -> Text
tooRecent package held = case held of
  [] -> ""
  _ ->
    "\n  " <> Text.intercalate ", " (map (renderVersion . releaseVersion) held)
      <> " was published within the minimum release age; `pudu install "
      <> renderPackageId package <> "@" <> renderVersion (releaseVersion (last held))
      <> "` accepts it for this project, or lower min-release-age under [install] in pudu.toml"

unusableText :: PackageId -> [ReleaseInfo] -> Text
unusableText package unusable =
  Text.concat
    [ "\n  " <> renderPackageId package <> " " <> renderVersion (releaseVersion r) <> " cannot be installed: its dependency " <> problem
    | r <- unusable
    , Just problem <- [releaseProblem r]
    ]

available :: [ReleaseInfo] -> Text
available releases =
  if null releases
    then "  it has no releases"
    else "  released: " <> Text.intercalate ", " (map (renderVersion . releaseVersion) (take shownReleases (sortBy (comparing (Down . releaseVersion)) releases)))

{-| Releases listed in a message, newest first. -}
shownReleases :: Int
shownReleases = 8
