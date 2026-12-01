{-| @Lifecycle.Features — the unstable features a package accepts, read from
    `[unstable] features = ["name", ...]` in its manifest. -}
module Pudu.Lifecycle.Features
  ( acceptedFeatures
  , acceptedFeaturesFor
  ) where

import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Manifest (findManifestRoot)
import System.FilePath (takeDirectory, (</>))

{-| The features the manifest above a program's root file accepts; a program
    with no manifest accepts none. -}
acceptedFeaturesFor :: FilePath -> IO (Set Text)
acceptedFeaturesFor rootPath = do
  found <- findManifestRoot (takeDirectory rootPath)
  case found of
    Nothing -> pure Set.empty
    Just root -> acceptedFeatures <$> TextIO.readFile (root </> "pudu.toml")

{-| The quoted names of `features` in the `[unstable]` table. -}
acceptedFeatures :: Text -> Set Text
acceptedFeatures contents = go "" (Text.lines contents)
 where
  go _ [] = Set.empty
  go section (raw : rest) =
    let line = Text.strip (Text.takeWhile (/= '#') raw)
     in case Text.stripPrefix "[" line >>= Text.stripSuffix "]" of
          Just heading -> go (Text.strip heading) rest
          Nothing
            | section == "unstable"
            , (key, value) <- Text.breakOn "=" line
            , Text.strip key == "features"
            , not (Text.null value) ->
                names (Text.drop 1 value) <> go section rest
            | otherwise -> go section rest
  names value =
    Set.fromList
      [ name
      | item <- Text.splitOn "," (Text.dropAround (`elem` ("[] " :: String)) (Text.strip value))
      , Just name <- [Text.stripPrefix "\"" (Text.strip item) >>= Text.stripSuffix "\""]
      , not (Text.null name)
      ]
