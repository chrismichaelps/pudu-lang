{-| @Lifecycle.Settings — manifest lifecycle settings -}
module Pudu.Lifecycle.Settings
  ( LifecycleSettings (..)
  , noSettings
  , lifecycleSettings
  , lifecycleSettingsFor
  ) where

import Data.Maybe (listToMaybe, mapMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Manifest (findManifestRoot)
import Pudu.Package.ProjectFile (readProjectFile)
import Pudu.Package.Version (Version (..))
import System.FilePath (takeDirectory, (</>))

data LifecycleSettings = LifecycleSettings
  { settingsFeatures :: !(Set Text)
  {-| Lower bound of `package.language`; none disables E3113. -}
  , settingsTarget :: !(Maybe Version)
  {-| `[api] since = "required"`: W3007 for exports without an effective `since`. -}
  , settingsRequireSince :: !Bool
  }
  deriving stock (Eq, Show)

{-| Settings of a program without a manifest. -}
noSettings :: LifecycleSettings
noSettings = LifecycleSettings Set.empty Nothing False

{-| Settings of the manifest above a root file. A manifest that cannot be read
    gives none here, and is reported where the project is loaded. -}
lifecycleSettingsFor :: FilePath -> IO LifecycleSettings
lifecycleSettingsFor rootPath = do
  found <- findManifestRoot (takeDirectory rootPath)
  case found of
    Nothing -> pure noSettings
    Just root -> do
      loaded <- readProjectFile (root </> "pudu.toml")
      pure (either (const noSettings) lifecycleSettings loaded)

lifecycleSettings :: Text -> LifecycleSettings
lifecycleSettings contents =
  LifecycleSettings
    { settingsFeatures = Set.fromList (concatMap names (valuesOf "unstable" "features"))
    , settingsTarget = listToMaybe (valuesOf "package" "language") >>= lowerBound . unquoted
    , settingsRequireSince = map unquoted (valuesOf "api" "since") == ["required"]
    }
 where
  valuesOf wanted key = go "" (Text.lines contents)
   where
    go _ [] = []
    go section (raw : rest) =
      let line = Text.strip (Text.takeWhile (/= '#') raw)
       in case Text.stripPrefix "[" line >>= Text.stripSuffix "]" of
            Just heading -> go (Text.strip heading) rest
            Nothing
              | section == wanted
              , (written, value) <- Text.breakOn "=" line
              , Text.strip written == key
              , not (Text.null value) ->
                  Text.strip (Text.drop 1 value) : go section rest
              | otherwise -> go section rest
  unquoted = Text.dropAround (== '"')
  names value =
    [ name
    | item <- Text.splitOn "," (Text.dropAround (`elem` ("[] " :: String)) value)
    , Just name <- [Text.stripPrefix "\"" (Text.strip item) >>= Text.stripSuffix "\""]
    , not (Text.null name)
    ]

-- Version of the first `>=`, `>`, `=` or bare clause of a `package.language` constraint.
lowerBound :: Text -> Maybe Version
lowerBound raw = listToMaybe (mapMaybe floor' (Text.words raw))
 where
  floor' clause =
    let (operator, number) = Text.span (`elem` ("><=!" :: String)) clause
     in if operator `elem` ["", "=", "==", ">=", ">"] then release number else Nothing
  release number = case mapM numeral (Text.splitOn "." number) of
    Just parts@(_ : _) | length parts <= 4 ->
      case take 3 (parts <> repeat 0) of
        [major, minor, patch] -> Just (Version major minor patch [])
        _ -> Nothing
    _ -> Nothing
  numeral part
    | not (Text.null part) && Text.all (\c -> c >= '0' && c <= '9') part = Just (read (Text.unpack part))
    | otherwise = Nothing
