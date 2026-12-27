{-| @Test.Compiler.Program.LifecycleSpec — lifecycle declaration and use diagnostics -}
module Pudu.Compiler.Program.LifecycleSpec
  ( testLifecycleDeclarations
  ) where

import Pudu.Compiler.Program.Common (codes)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| One fixture per lifecycle code; accepted fixtures check clean. -}
testLifecycleDeclarations :: IO Property
testLifecycleDeclarations = do
  inherited <- codes "test-fixtures/lifecycle/Inherited.pudu"
  copied <- codes "test-fixtures/lifecycle/Copied.pudu"
  badVersion <- codes "test-fixtures/lifecycle/BadVersion.pudu"
  outOfOrder <- codes "test-fixtures/lifecycle/OutOfOrder.pudu"
  conflicting <- codes "test-fixtures/lifecycle/Conflicting.pudu"
  private <- codes "test-fixtures/lifecycle/Private.pudu"
  replacement <- codes "test-fixtures/lifecycle/Replacement.pudu"
  imported <- codes "test-fixtures/lifecycle/ImportedReplacement.pudu"
  uses <- codes "test-fixtures/lifecycle/use/Main.pudu"
  accepted <- codes "test-fixtures/lifecycle/accepted/Main.pudu"
  target <- codes "test-fixtures/lifecycle/target/Main.pudu"
  removed <- codes "test-fixtures/lifecycle/removed/Main.pudu"
  required <- codes "test-fixtures/lifecycle/required/Main.pudu"
  pure $ conjoin
    [ counterexample "inheritance through header, declarations and members is accepted" (inherited === [])
    , counterexample "a type made from another one does not answer for the marks its copied fields carry" (copied === [])
    , counterexample "a version that is no release is E3107" (badVersion === ["E3107"])
    , counterexample "versions out of order are E3108" (outOfOrder === ["E3108", "E3108", "E3108"])
    , counterexample "contradicting or repeated attributes are E3109"
        (conflicting === ["E3109", "E3109", "E3109", "E3109"])
    , counterexample "lifecycle on a private declaration or beyond since on an impl is E3110"
        (private === ["E3110", "E3110"])
    , counterexample "a replacement naming nothing, itself, or an unstable declaration is E3111"
        (replacement === ["E3111", "E3111", "E3111"])
    , counterexample "a replacement in an imported module must be exported there" (imported === ["E3111"])
    , counterexample "unstable and deprecated uses from another package warn once each, outside deprecated callers"
        (uses === ["W3006", "W3005", "W3006", "W3005"])
    , counterexample "a feature the manifest accepts is not warned" (accepted === [])
    , counterexample "a language-package declaration newer than package.language's lower bound is E3113"
        (target === ["E3113"])
    , counterexample "a name the package ledger lists as removed is E3114; an unknown name keeps its code"
        (removed === ["E3114", "E3033"])
    , counterexample "an export without since is W3007 when the manifest requires since"
        (required === ["W3007", "W3007"])
    ]
