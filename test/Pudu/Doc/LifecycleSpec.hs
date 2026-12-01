{-| @Test.Doc.LifecycleSpec — lifecycle in documentation, hover and completion -}
module Pudu.Doc.LifecycleSpec
  ( testDocLifecycle
  ) where

import qualified Data.Text as Text
import Pudu.Compiler.Program (compileProgram, programDocs)
import Pudu.Doc (DocEntry (..), indexEntries)
import Pudu.Doc.Json (encodeEntry)
import Pudu.Lifecycle.Value (Deprecation (..), Lifecycle (..))
import Pudu.Lsp.Feature (completionItem, hoverContents)
import Pudu.Lsp.Json (Json (..), lookupField)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

{-| Entries carry effective lifecycle; doc JSON, hover and completion show it. -}
testDocLifecycle :: IO Property
testDocLifecycle = do
  program <- compileProgram "test-fixtures/lifecycle/Inherited.pudu"
  let entries = indexEntries (programDocs program)
      named wanted = [entry | entry <- entries, docName entry == wanted]
  pure $ case (named "surface", named "area") of
    ([surface], [area]) -> conjoin
      [ counterexample "deprecation is on the entry"
          (fmap deprecationNote (lifecycleDeprecation (docLifecycle surface)) === Just "area is width times height")
      , counterexample "doc JSON carries lifecycle"
          (property (Text.isInfixOf "\"lifecycle\":{\"since\":\"0.1.2\"" (encodeEntry surface)))
      , counterexample "hover shows the lifecycle line"
          (property (Text.isInfixOf "deprecated in 0.1.4: area is width times height · use Inherited.area" (hoverContents surface)))
      , counterexample "a deprecated completion is tagged"
          (lookupField "tags" (completionItem surface) === Just (JsonArray [JsonNumber 1]))
      , counterexample "a current completion carries no tag"
          (lookupField "tags" (completionItem area) === Just (JsonArray []))
      ]
    found -> counterexample ("unexpected entries: " <> show found) False
