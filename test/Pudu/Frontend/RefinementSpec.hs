{-| @Test.Frontend.RefinementSpec — refinement types are built only by their
    generated `try` constructor, within a module and across imports. -}
module Pudu.Frontend.RefinementSpec
  ( refinementProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

refinementProperties :: [(String, IO Property)]
refinementProperties =
  [ ("refinement types reject direct construction locally and across imports", testDirectConstruction)
  ]

-- Net is an in-memory dependency; each root imports it its own way.
programCodes :: [Text] -> IO [Text]
programCodes ls = do
  src <- newSource (SourceName "Root.pudu") (Text.unlines ls)
  prog <- compileProgramSourceOver overlay root src
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog))
 where
  root = "/tmp/pudu-refinement-overlay"
  overlay =
    Map.fromList
      [ (root <> "/Net.pudu", Text.unlines ["module Net", "export type Port = Int where self >= 1 && self <= 65535"])
      ]

testDirectConstruction :: IO Property
testDirectConstruction = do
  localCodes <- programCodes
    [ "module Root"
    , "type Port = Int where self >= 1 && self <= 65535"
    , "fn pick(flag: Bool) -> Port {"
    , "  if flag {"
    , "    Port{value: 70000}"
    , "  } else {"
    , "    Port{value: 1}"
    , "  }"
    , "}"
    , "export fn run() -> Int {"
    , "  let p = pick(true)"
    , "  Port{..p, value: 0}.value"
    , "}"
    ]
  selectiveCodes <- programCodes
    [ "module Root"
    , "import Net { Port }"
    , "export fn run() -> Int { Port{value: 70000}.value }"
    ]
  qualifiedCodes <- programCodes
    [ "module Root"
    , "import Net"
    , "export fn run() -> Int { Net.Port{value: 70000}.value }"
    ]
  checkedCodes <- programCodes
    [ "module Root"
    , "import Net"
    , "type Small = Int where self >= 1 && self <= 9"
    , "export fn run() -> Int {"
    , "  let local = match trySmall(3) {"
    , "    case Ok(s) => s.value"
    , "    case Err(_) => 0"
    , "  }"
    , "  match Net.tryPort(8080) {"
    , "    case Ok(port) => port.value + local"
    , "    case Err(_) => 0"
    , "  }"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "literals in branches and record updates are each E1075" (localCodes === ["E1075", "E1075", "E1075"])
    , counterexample "a selectively imported refinement is E1075" (selectiveCodes === ["E1075"])
    , counterexample "a qualified imported refinement is E1075" (qualifiedCodes === ["E1075"])
    , counterexample "try constructors and reading `value` compile clean" (checkedCodes === [])
    ]
