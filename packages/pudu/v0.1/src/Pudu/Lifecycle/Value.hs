{-| @Lifecycle.Value — what a declaration's lifecycle attributes say, and how a
    member's lifecycle follows from its parent's. -}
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

{-| Stable is the absence of `@unstable`; a stabilized declaration keeps the
    release from which its compatibility promise holds. -}
data Stability
  = Stable
  | Unstable !Text
  | Stabilized !Version
  deriving stock (Eq, Show)

{-| The release that deprecated a declaration, and why. -}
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

{-| Names a lifecycle entry within its module: a top-level declaration, a
    member of one (field, variant, trait member, impl method), or an impl by
    the trait and target it joins. -}
data LifecycleKey
  = TopKey !Text
  | MemberKey !Text !Text
  | ImplKey !Text !Text
  deriving stock (Eq, Ord, Show)

{-| A declaration with no lifecycle attribute of its own or inherited. -}
unannotated :: Lifecycle
unannotated = Lifecycle Nothing Stable Nothing Nothing

isUnannotated :: Lifecycle -> Bool
isUnannotated = (== unannotated)

{-| A member's effective lifecycle under its parent's: `since` and
    instability carry down when the member writes none, the earliest
    deprecation wins, and a replacement path stays with the declaration that
    names it. -}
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
