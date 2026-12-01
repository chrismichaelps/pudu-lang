{-| @Test.Compiler.Program.LifecycleSpec — lifecycle attributes describe the
    exported API consistently.

    Each fixture breaks one declaration rule, so every code is shown where it
    is raised and nowhere else; the accepted fixtures cover inheritance from
    the module header through declarations to members. -}
module Pudu.Compiler.Program.LifecycleSpec
  ( testLifecycleDeclarations
  ) where

import Pudu.Compiler.Program.Common (codes)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| Inherited lifecycle and local or imported replacements are accepted; each
    of E3107 to E3111 is raised by its own fixture; uses of another package's
    deprecated or unstable declarations warn unless exempt or accepted. -}
testLifecycleDeclarations :: IO Property
testLifecycleDeclarations = do
  inherited <- codes "test-fixtures/lifecycle/Inherited.pudu"
  badVersion <- codes "test-fixtures/lifecycle/BadVersion.pudu"
  outOfOrder <- codes "test-fixtures/lifecycle/OutOfOrder.pudu"
  conflicting <- codes "test-fixtures/lifecycle/Conflicting.pudu"
  private <- codes "test-fixtures/lifecycle/Private.pudu"
  replacement <- codes "test-fixtures/lifecycle/Replacement.pudu"
  imported <- codes "test-fixtures/lifecycle/ImportedReplacement.pudu"
  uses <- codes "test-fixtures/lifecycle/use/Main.pudu"
  accepted <- codes "test-fixtures/lifecycle/accepted/Main.pudu"
  pure $ conjoin
    [ counterexample "inheritance through header, declarations and members is accepted" (inherited === [])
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
    ]
