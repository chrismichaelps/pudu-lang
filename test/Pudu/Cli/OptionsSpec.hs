{-| @Test.Cli.OptionsSpec — a command's options are read, switched off, and refused -}
module Pudu.Cli.OptionsSpec
  ( optionProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Cli.Options (OptionForm (..), readOptions)

optionProperties :: [(String, IO Property)]
optionProperties =
  [ ("a command's options read alike before and after its paths", pure testOrder)
  , ("an option switched off is checked and has no effect", pure testSwitchedOff)
  ]

data Setting = Loud | Level Text
  deriving stock (Eq, Show)

table :: Map Text (OptionForm Setting)
table = Map.fromList
  [ ("--loud", Switch Loud)
  , ("--level", Taking "a level" (\value ->
      if value == "high" then Right (Level value) else Left ("demo: no level " <> value)))
  ]

reading :: [String] -> Either Text ([Setting], [FilePath])
reading = readOptions "demo" table

testOrder :: Property
testOrder = conjoin
  [ reading ["--loud", "--level", "high", "a", "b"] === Right ([Loud, Level "high"], ["a", "b"])
  , reading ["a", "--loud", "b", "--level", "high"] === Right ([Loud, Level "high"], ["a", "b"])
  , counterexample "-- ends the options" (reading ["--loud", "--", "--level", "-/-loud"] === Right ([Loud], ["--level", "-/-loud"]))
  , counterexample "a lone dash is a path" (reading ["-"] === Right ([], ["-"]))
  , reading ["--other"] === Left "demo: unknown option --other"
  , reading ["-x"] === Left "demo: unknown option -x"
  , reading ["--level"] === Left "demo: --level requires a level"
  ]

testSwitchedOff :: Property
testSwitchedOff = conjoin
  [ reading ["-/-loud", "a", "-/-level", "high", "b"] === Right ([], ["a", "b"])
  , counterexample "an unknown name" (reading ["-/-other"] === Left "demo: unknown option -/-other")
  , counterexample "no name" (reading ["-/"] === Left "demo: unknown option -/")
  , counterexample "a missing value" (reading ["-/-level"] === Left "demo: --level requires a level")
  , counterexample "a refused value" (reading ["-/-level", "low"] === Left "demo: no level low")
  ]
