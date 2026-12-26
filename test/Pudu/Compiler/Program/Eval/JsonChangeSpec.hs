{-| @Test.Compiler.Program.Eval.JsonChangeSpec — addresses into JSON, patches
    of it, and the map whose keys outlive their items. -}
module Pudu.Compiler.Program.Eval.JsonChangeSpec
  ( testJsonChanges
  ) where

import Pudu.Compiler.Program.Common (runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

-- | Each fixture answers how many of its assertions held.
testJsonChanges :: IO Property
testJsonChanges = conjoin <$> mapM evaluated
  [ ("an address reads, adds, removes and replaces one value", "UsesJsonPointerAll", "45")
  , ("a patch applies whole, and the difference of two values is one", "UsesJsonPatchAll", "65")
  , ("a key finds its own item or nothing", "UsesSlotMapAll", "19")
  ]
 where
  evaluated (claim, fixture, expected) = do
    answer <- runEntry ("test-fixtures/stdlib/" <> fixture <> ".pudu")
    pure (counterexample claim (answer === Just expected))
