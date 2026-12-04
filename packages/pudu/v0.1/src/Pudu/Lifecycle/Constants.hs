{-| @Lifecycle.Constants — lifecycle names, schemas and diagnostic codes -}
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
  , targetUnavailable
  , languagePackages
  , removedName
  , unresolvedCodes
  , sinceMissing
  , sinceContradicted
  , completionDeprecatedTag
  , diagnosticTags
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree (AttributeParameter (..))

{-| Owner of the lifecycle attributes. -}
lifecycleModule :: ModuleName
lifecycleModule = ModuleName ("Std" :| ["Lifecycle"])

{-| Lifecycle attribute names. -}
lifecycleAttributes :: Set Text
lifecycleAttributes = Map.keysSet lifecycleSchemas

{-| Whether an attribute's declaring module is `Std.Lifecycle`. -}
isLifecycleOwner :: Maybe ModuleName -> Bool
isLifecycleOwner owner = owner == Just lifecycleModule

{-| An attribute written on a declaration kind that does not admit it. -}
attributeNotAdmitted :: Text
attributeNotAdmitted = "E1064"

{-| Conflicting attribute declaration, or a lifecycle name declared outside `Std.Lifecycle`. -}
attributeRedeclared :: Text
attributeRedeclared = "E3106"

{-| Argument kinds per lifecycle attribute; declared in every module. -}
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

{-| Lifecycle on a private declaration, or more than `@since` on an impl. -}
lifecycleOnPrivate :: Text
lifecycleOnPrivate = "E3110"

{-| A `@use_instead` path that names no current exported declaration. -}
lifecycleReplacement :: Text
lifecycleReplacement = "E3111"

{-| Use of a deprecated declaration from another package. -}
deprecatedUse :: Text
deprecatedUse = "W3005"

{-| Use of an unstable declaration behind a feature the package does not accept. -}
unstableUse :: Text
unstableUse = "W3006"

{-| Use of a declaration newer than the lower bound of `package.language`. -}
targetUnavailable :: Text
targetUnavailable = "E3113"

{-| Module roots versioned with the compiler. -}
languagePackages :: Set Text
languagePackages = Set.fromList ["Std", "Ark"]

{-| Unresolved name listed in a removal ledger. -}
removedName :: Text
removedName = "E3114"

{-| Unresolved-name codes checked against the removal ledger. -}
unresolvedCodes :: Set Text
unresolvedCodes = Set.fromList ["E2010", "E2011", "E2013", "E3033"]

{-| Editor protocol completion tag for a deprecated item. -}
completionDeprecatedTag :: Double
completionDeprecatedTag = 1

{-| Editor protocol diagnostic tags per diagnostic code; 2 marks deprecated use. -}
diagnosticTags :: Map Text [Int]
diagnosticTags = Map.fromList [(deprecatedUse, [2])]

{-| Exported declaration without an effective `since`, when the manifest requires one. -}
sinceMissing :: Text
sinceMissing = "W3007"

{-| A `since` that differs from the baseline index. -}
sinceContradicted :: Text
sinceContradicted = "E3112"
