{-| @Test.Compiler.Program.Eval.LibrarySpec — standard modules that stand on their own -}
module Pudu.Compiler.Program.Eval.LibrarySpec
  ( testLibraryEvaluation
  ) where

import Pudu.Compiler.Program.Common (runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| Each fixture answers how many of its assertions held. -}
testLibraryEvaluation :: IO Property
testLibraryEvaluation = conjoin <$> mapM evaluated
  [ ("a name divides into words and is spelled from them", "UsesTextCaseAll", "17")
  , ("words joined into a command line divide into the same words", "UsesProcessWordsAll", "19")
  , ("text survives each encoding and damage is named", "UsesTextEncodingAll", "20")
  , ("values take their shortest form and damaged input is refused", "UsesMessagePackAll", "55")
  , ("callers of one key share one run", "UsesConcurrentFlightAll", "11")
  ]
 where
  evaluated (claim, fixture, expected) = do
    answer <- runEntry ("test-fixtures/stdlib/" <> fixture <> ".pudu")
    pure (counterexample claim (answer === Just expected))
