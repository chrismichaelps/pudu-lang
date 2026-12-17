{-| @Test.Compiler.Entry — which checked modules are programs -}
module Pudu.Compiler.EntrySpec (entryProperties) where

import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Compiler.Entry (entryRefusals)
import Pudu.Diagnostic (Diagnostic, diagnosticCodeText, diagnosticCode, diagnosticSpan)
import Pudu.Diagnostic.Render (RenderStyle (PlainStyle), defaultRenderConfig, renderDiagnosticsWith)
import Pudu.Source (Source, SourceName (..), newSource, spanEnd, spanStart, unOffset)
import Test.QuickCheck (Property, counterexample, (===))

entryProperties :: [(String, IO Property)]
entryProperties =
  [ ("a parameterless main makes a module a program", testProgram)
  , ("an async main makes a module a program", testAsync)
  , ("a module with no main is refused once, at its name", testMissing)
  , ("a main with parameters is refused at its name", testParameters)
  , ("a module with no main still checks as a library", testLibrary)
  , ("the missing-entry refusal reads as written", testRendered)
  ]

testProgram :: IO Property
testProgram = codesOf "module Probe\n\nfn main() { print(\"hi\") }\n" >>= \codes -> pure (codes === [])

testAsync :: IO Property
testAsync = codesOf "module Probe\n\nasync fn main() -> Result[(), Str] { Ok(()) }\n" >>= \codes -> pure (codes === [])

testMissing :: IO Property
testMissing = do
  (_, refusals) <- refusalsOf geometry
  pure $ counterexample (show refusals) $
    map (\value -> (Text.unpack (diagnosticCodeText (diagnosticCode value)), spanOffsets value)) refusals === [("E2020", (7, 15))]

testParameters :: IO Property
testParameters = do
  (_, refusals) <- refusalsOf "module Probe\n\nfn main(n: Int) -> Int { n }\n"
  pure $ counterexample (show refusals) $
    map (\value -> (Text.unpack (diagnosticCodeText (diagnosticCode value)), spanOffsets value)) refusals === [("E2021", (17, 21))]

testLibrary :: IO Property
testLibrary = do
  result <- compileText geometry
  pure $ counterexample (show (compileDiagnostics result)) $
    map (Text.unpack . diagnosticCodeText . diagnosticCode) (compileDiagnostics result) === []

testRendered :: IO Property
testRendered = do
  (source, refusals) <- refusalsOf geometry
  pure $ renderDiagnosticsWith (defaultRenderConfig PlainStyle) source refusals === Text.intercalate "\n"
    [ "error[E2020]: Geometry has no main function, so there is nothing to run"
    , "  --> Probe.pudu:1:8"
    , "   |"
    , " 1 | module Geometry"
    , "   |        ^^^^^^^^"
    , "   = help: add `fn main()`, or import Geometry from a module that has one" ]

geometry :: String
geometry = "module Geometry\n\n/// The area of a circle.\nexport fn area(r: Float64) -> Float64 = 3.14159 * r * r\n"

compileText :: String -> IO CompileResult
compileText text = newSource (SourceName "Probe.pudu") (Text.pack text) >>= runCompile

refusalsOf :: String -> IO (Source, [Diagnostic])
refusalsOf text = do
  source <- newSource (SourceName "Probe.pudu") (Text.pack text)
  result <- runCompile source
  pure (source, maybe [] entryRefusals (compileModule result))

codesOf :: String -> IO [String]
codesOf text = map (Text.unpack . diagnosticCodeText . diagnosticCode) . snd <$> refusalsOf text

{-| Where a refusal points, as offsets into its source. -}
spanOffsets :: Diagnostic -> (Int, Int)
spanOffsets value = let spanValue = diagnosticSpan value in (unOffset (spanStart spanValue), unOffset (spanEnd spanValue))
