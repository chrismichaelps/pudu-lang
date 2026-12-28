{-| @Test.Doc.KindSpec — declaration kinds, documented templates, and the built-in catalogue -}
module Pudu.Doc.KindSpec
  ( kindProperties
  ) where

import qualified Data.List as List
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Cli.Api (apiIndex)
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver, programDocs)
import Pudu.Diagnostic (hasErrors)
import Pudu.Doc (DocEntry (..), entrySignature, indexEntries, withoutRepeats)
import Pudu.Doc.Json (encodeEntry)
import Pudu.Doc.Kind (DocKind (..), KindFacts (..), KindForm (..), HeaderDoc (..), formFacts)
import Pudu.Frontend.Expand.Template.Builtin (BuiltinTemplate (..), builtinTemplates)
import Pudu.Lsp.Feature (completionItem, hoverContents)
import Pudu.Lsp.Json (Json (..), lookupField)
import qualified Pudu.Lsp.Json as Json
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

kindProperties :: [(String, IO Property)]
kindProperties =
  [ ("every documented kind has a label and a section of its own", testKindFacts)
  , ("template declarations are documented as written", testTemplateEntries)
  , ("the API index lists each exported template and attribute once and private ones never", testTemplateExports)
  , ("declarations bounded by a shape are documented as written, and their copies never", testShapedEntries)
  , ("a module that does not compile documents no templates", testBrokenModule)
  , ("a built-in template is catalogued under the name its header gives", testBuiltinHeaders)
  , ("an index of several files lists each declaration once, where it is first met", testRepeats)
  ]

testRepeats :: IO Property
testRepeats = do
  shapes <- indexed templateModule
  other <- indexed "module Other\n/// Another first.\nexport fn first() -> Int { 1 }\n"
  pure $ conjoin
    [ withoutRepeats (shapes <> other <> shapes) === shapes <> other
    , withoutRepeats (other <> shapes) === other <> shapes
    ]
 where
  indexed text = do
    source <- newSource (SourceName "index.pudu") text
    programDocs <$> compileProgramSourceOver Map.empty "." source

testKindFacts :: IO Property
testKindFacts = pure $ conjoin
  [ counterexample (show form) $ conjoin
      [ property (not (Text.null (factLabel facts)))
      , property (not (Text.null (factNoun facts)))
      , property (not (Text.null (factSection facts)))
      ]
  | form <- [minBound .. maxBound :: KindForm]
  , let facts = formFacts form
  ]

templateModule :: Text
templateModule = Text.unlines
  [ "module Shapes"
  , "/// A function before the templates."
  , "export fn first() -> Int { 1 }"
  , "export template Plain[T] { T }"
  , "/// Keep the named fields."
  , "@since(\"0.1.5\")"
  , "export template Kept[T extends { id: Int }, K = #{ id }] { T only K }"
  , "/// Not for importers."
  , "template Hidden[T] { Option[T] }"
  , "/// A record."
  , "export type User = { id: Int, name: Str }"
  , "/// A mark for tools."
  , "export attribute marked(Str)"
  , "/// A function after the templates."
  , "export fn last() -> Int { 2 }"
  ]

compiledShapes :: IO ProgramResult
compiledShapes = do
  source <- newSource (SourceName "Shapes.pudu") templateModule
  compileProgramSourceOver Map.empty "." source

testTemplateEntries :: IO Property
testTemplateEntries = do
  program <- compiledShapes
  let entries = indexEntries (programDocs program)
      templates = [(entry, described) | entry <- entries, DocTemplate described <- [docKind entry]]
      kept = [entry | (entry, _) <- templates, docName entry == "Kept"]
  pure $ counterexample (show (programDiagnostics program, entries)) $ conjoin
    [ hasErrors (programDiagnostics program) === False
    , map docName entries === ["first", "Plain", "Kept", "Hidden", "User", "marked", "last"]
    , map (entrySignature . fst) templates === map Just
        ["template Plain[T]", "template Kept[T extends { id: Int }, K = #{id}]", "template Hidden[T]"]
    , map (headerExported . snd) templates === [True, True, False]
    , map docComment entries ===
        [ ["A function before the templates."], [], ["Keep the named fields."]
        , ["Not for importers."], ["A record."], ["A mark for tools."], ["A function after the templates."]
        ]
    , map (docSignature . fst) templates === [Nothing, Nothing, Nothing]
    , property (all (Text.isInfixOf "\"since\":\"0.1.5\"" . encodeEntry) kept)
    , property (all (Text.isInfixOf "\"kind\":\"template\"" . encodeEntry . fst) templates)
    , property (all (Text.isInfixOf "template in `Shapes`" . hoverContents . fst) templates)
    , map (lookupField "detail" . completionItem) kept ===
        [Just (JsonText "template Kept[T extends { id: Int }, K = #{id}]")]
    ]

testTemplateExports :: IO Property
testTemplateExports = do
  program <- compiledShapes
  let written = apiIndex "0.0.0" [program]
      names = case Json.parse written >>= lookupField "exports" of
        Just (JsonArray items) -> [name | item <- items, Just (JsonText name) <- [lookupField "name" item]]
        _ -> []
  pure $ counterexample (Text.unpack written) $ conjoin
    [ [length (filter (== name) names) | name <- ["Plain", "Kept", "User", "marked", "first", "last"]] === [1, 1, 1, 1, 1, 1]
    , property ("Hidden" `notElem` names)
    , property ("\"since\":\"0.1.5\"" `Text.isInfixOf` written)
    ]

shapedModule :: Text
shapedModule = Text.unlines
  [ "module Names"
  , "type User = { name: Str }"
  , "type Tagged = { user: User, tag: { text: Str } }"
  , "/// What it is called."
  , "@since(\"0.1.5\")"
  , "export fn nameOf[T extends { name: Str }](value: &T, end: Str = \"\") -> Str where T: Clone { value.name }"
  , "/// One of them."
  , "export type Box[T extends { name: Str }] = { item: T }"
  , "fn held[T extends { name: Str }](value: T) -> Str { value.name }"
  , "export type Held = Box[User]"
  , "export fn plain(user: User, box: Box[User]) -> Str { \"{nameOf[User](&user)}{held[User](box.item)}\" }"
  ]

testShapedEntries :: IO Property
testShapedEntries = do
  source <- newSource (SourceName "Names.pudu") shapedModule
  program <- compileProgramSourceOver Map.empty "." source
  let entries = indexEntries (programDocs program)
      shaped = [entry | entry <- entries, docName entry `elem` ["nameOf", "Box", "held"]]
      written = apiIndex "0.0.0" [program]
      exported = case Json.parse written >>= lookupField "exports" of
        Just (JsonArray items) -> [name | item <- items, Just (JsonText name) <- [lookupField "name" item]]
        _ -> []
  pure $ counterexample (show (programDiagnostics program, entries, exported)) $ conjoin
    [ hasErrors (programDiagnostics program) === False
    , map docName entries === ["User", "Tagged", "nameOf", "Box", "held", "Held", "plain"]
    , map entrySignature shaped === map Just
        [ "fn nameOf[T extends { name: Str }](value: &T, end: Str = \"\") -> Str where T: Clone"
        , "type Box[T extends { name: Str }]"
        , "fn held[T extends { name: Str }](value: T) -> Str"
        ]
    , map docComment shaped === [["What it is called."], ["One of them."], []]
    , List.sort exported === ["Box", "Held", "nameOf", "plain"]
    , property ("\"since\":\"0.1.5\"" `Text.isInfixOf` written)
    , property (not ("__Pudu" `Text.isInfixOf` written))
    ]

testBrokenModule :: IO Property
testBrokenModule = do
  source <- newSource (SourceName "Broken.pudu")
    (Text.unlines ["module Broken", "export template Kept[T] { T }", "export fn broken() -> Int { missing }"])
  program <- compileProgramSourceOver Map.empty "." source
  pure $ conjoin
    [ hasErrors (programDiagnostics program) === True
    , indexEntries (programDocs program) === []
    , property (not ("Kept" `Text.isInfixOf` apiIndex "0.0.0" [program]))
    ]

testBuiltinHeaders :: IO Property
testBuiltinHeaders = pure $ conjoin
  [ counterexample (Text.unpack name) $ conjoin
      [ property (("template " <> name <> "[") `Text.isPrefixOf` builtinHeader found)
      , property (not (Text.null (builtinSummary found)))
      ]
  | (name, found) <- Map.toList builtinTemplates
  ]
