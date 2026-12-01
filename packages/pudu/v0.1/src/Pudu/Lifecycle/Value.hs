{-| @Lifecycle.Value — lifecycle record, keys and inheritance -}
module Pudu.Lifecycle.Value
  ( Stability (..)
  , Deprecation (..)
  , Lifecycle (..)
  , LifecycleKey (..)
  , unannotated
  , isUnannotated
  , inherit
  ) where

import Data.Text (Text)
import Pudu.Package.Version (Version)

{-| Stability state; `Stable` when no `@unstable` is written. -}
data Stability
  = Stable
  | Unstable !Text
  | Stabilized !Version
  deriving stock (Eq, Show)

{-| Deprecating release and note. -}
data Deprecation = Deprecation
  { deprecatedIn :: !Version
  , deprecationNote :: !Text
  }
  deriving stock (Eq, Show)

{-| The effective lifecycle of one declaration or member. -}
data Lifecycle = Lifecycle
  { lifecycleSince :: !(Maybe Version)
  , lifecycleStability :: !Stability
  , lifecycleDeprecation :: !(Maybe Deprecation)
  , lifecycleUseInstead :: !(Maybe Text)
  }
  deriving stock (Eq, Show)

{-| Entry key within a module: top-level name, member of a declaration, or impl by trait and target. -}
data LifecycleKey
  = TopKey !Text
  | MemberKey !Text !Text
  | ImplKey !Text !Text
  deriving stock (Eq, Ord, Show)

{-| Lifecycle with no attribute written or inherited. -}
unannotated :: Lifecycle
unannotated = Lifecycle Nothing Stable Nothing Nothing

isUnannotated :: Lifecycle -> Bool
isUnannotated = (== unannotated)

{-| Member lifecycle under a parent: inherits `since` and instability when unwritten;
    earliest deprecation; replacement path not inherited. -}
inherit :: Lifecycle -> Lifecycle -> Lifecycle
inherit parent own = Lifecycle
  { lifecycleSince = maybe (lifecycleSince parent) Just (lifecycleSince own)
  , lifecycleStability = case (lifecycleStability parent, lifecycleStability own) of
      (Unstable feature, Stable) -> Unstable feature
      (_, written) -> written
  , lifecycleDeprecation = earliest (lifecycleDeprecation parent) (lifecycleDeprecation own)
  , lifecycleUseInstead = lifecycleUseInstead own
  }
 where
  earliest (Just above) (Just here)
    | deprecatedIn above < deprecatedIn here = Just above
    | otherwise = Just here
  earliest above here = maybe above Just here
