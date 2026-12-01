{-| @Lifecycle.Constants — the module that owns lifecycle attributes, their
    names, and the diagnostic codes that guard them. -}
module Pudu.Lifecycle.Constants
  ( lifecycleModule
  , lifecycleAttributes
  , isLifecycleOwner
  , attributeNotAdmitted
  , attributeRedeclared
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Syntax.Name (ModuleName (..))

{-| The module whose attribute declarations carry lifecycle meaning. -}
lifecycleModule :: ModuleName
lifecycleModule = ModuleName ("Std" :| ["Lifecycle"])

{-| The attribute names `Std.Lifecycle` declares; no other module may declare them. -}
lifecycleAttributes :: Set Text
lifecycleAttributes = Set.fromList ["since", "unstable", "stabilized", "deprecated", "use_instead"]

{-| Whether an attribute's declaring module is `Std.Lifecycle`. -}
isLifecycleOwner :: Maybe ModuleName -> Bool
isLifecycleOwner owner = owner == Just lifecycleModule

{-| An attribute written on a declaration kind that does not admit it. -}
attributeNotAdmitted :: Text
attributeNotAdmitted = "E1064"

{-| An attribute declared twice with different meanings, or a lifecycle name
    declared outside `Std.Lifecycle`. -}
attributeRedeclared :: Text
attributeRedeclared = "E3106"
