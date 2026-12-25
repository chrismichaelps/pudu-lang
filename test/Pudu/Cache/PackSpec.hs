{-| @Test.Cache.Pack — a pack gives back what was put in it, and only to the compiler it was made by -}
module Pudu.Cache.PackSpec (packProperties) where

import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Char8 as Char8
import Data.ByteString (ByteString)
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Numeric (showHex)
import Pudu.Cache.Pack (openPack, readPacked, writePack)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

packProperties :: [(String, IO Property)]
packProperties =
  [ ("every product put in a pack reads back whole", readsBack)
  , ("a pack made by another compiler is no pack", refusesOthers)
  , ("a pack cut short is no pack or lacks its last product", refusesPartial)
  ]

{-| The sizes include nothing at all and more than one read of a file. -}
products :: Map.Map String ByteString
products = Map.fromList
  [ (named number, ByteString.replicate (number * number * 37) (fromIntegral number)) | number <- [0 .. 60] ]

named :: Int -> String
named number = let digits = showHex (number * 7919) "" in digits <> replicate (64 - length digits) 'a'

readsBack :: IO Property
readsBack = withSystemTempDirectory "pudu-pack" $ \root -> do
  let path = root </> "products"
  written <- writePack "one" path (Map.insert "short" "left out" products)
  opened <- openPack "one" path
  case opened of
    Nothing -> pure (counterexample "the pack did not open" False)
    Just pack -> do
      found <- mapM (readPacked pack) (Map.keys products)
      absent <- mapM (readPacked pack) [named 61, replicate 64 '0', replicate 64 'z', "short", ""]
      pure $ conjoin
        [ written === Map.size products
        , found === map Just (Map.elems products)
        , absent === replicate 5 Nothing
        ]

refusesOthers :: IO Property
refusesOthers = withSystemTempDirectory "pudu-pack" $ \root -> do
  let path = root </> "products"
  _ <- writePack "one" path products
  other <- openPack "two" path
  longer <- openPack "on" path
  absent <- openPack "one" (root </> "nothing")
  ByteString.writeFile (root </> "text") (Char8.pack "not a pack")
  text <- openPack "one" (root </> "text")
  pure (conjoin (map (property . isNothing) [other, longer, absent, text]))

refusesPartial :: IO Property
refusesPartial = withSystemTempDirectory "pudu-pack" $ \root -> do
  let path = root </> "products"
  _ <- writePack "one" path products
  whole <- ByteString.readFile path
  ByteString.writeFile path (ByteString.take 200 whole)
  headless <- openPack "one" path
  ByteString.writeFile path (ByteString.take (ByteString.length whole - 1) whole)
  shortened <- openPack "one" path
  final <- maybe (pure Nothing) (`readPacked` fst (Map.findMax (Map.filter (not . ByteString.null) products))) shortened
  pure (conjoin [property (isNothing headless), property (isNothing final)])
