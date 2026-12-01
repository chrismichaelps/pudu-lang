{-| @Lifecycle.Constants — the module that owns lifecycle attributes, their
    names, and the diagnostic codes that guard them. -}
module Pudu.Lifecycle.Constants
  ( lifecycleModule
  , lifecycleAttributes
  , isLifecycleOwner
  , attributeNotAdmitted
  , attributeRedeclared
  , lifecycleVersion
  , lifecycleOrder
  , lifecycleConflict
  , lifecycleOnPrivate
  , lifecycleReplacement
  , lifecycleSchemas
  , deprecatedUse
  , unstableUse
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import Data.Text (Text)
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree (AttributeParameter (..))

{-| The module whose attribute declarations carry lifecycle meaning. -}
lifecycleModule :: ModuleName
lifecycleModule = ModuleName ("Std" :| ["Lifecycle"])

{-| The attribute names `Std.Lifecycle` declares; no other module may declare them. -}
lifecycleAttributes :: Set Text
lifecycleAttributes = Map.keysSet lifecycleSchemas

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

{-| The argument kinds of each lifecycle attribute. Every module starts with
    these declared, so no program imports `Std.Lifecycle` to write them. -}
lifecycleSchemas :: Map Text [AttributeParameter]
lifecycleSchemas = Map.fromList
  [ ("since", [TextParameter])
  , ("unstable", [TextParameter])
  , ("stabilized", [TextParameter])
  , ("deprecated", [TextParameter, TextParameter])
  , ("use_instead", [TextParameter])
  ]

{-| A lifecycle version argument that is not `MAJOR.MINOR.PATCH`. -}
lifecycleVersion :: Text
lifecycleVersion = "E3107"

{-| Lifecycle versions out of order, on one declaration or under its parent. -}
lifecycleOrder :: Text
lifecycleOrder = "E3108"

{-| Lifecycle attributes that contradict or repeat each other. -}
lifecycleConflict :: Text
lifecycleConflict = "E3109"

{-| Lifecycle on a declaration outside the exported API, or more than
    `@since` on an implementation. -}
lifecycleOnPrivate :: Text
lifecycleOnPrivate = "E3110"

{-| A `@use_instead` path that names no current exported declaration. -}
lifecycleReplacement :: Text
lifecycleReplacement = "E3111"

{-| A use of a deprecated declaration from another package. -}
deprecatedUse :: Text
deprecatedUse = "W3005"

{-| A use of an unstable declaration whose feature the package does not accept. -}
unstableUse :: Text
unstableUse = "W3006"
