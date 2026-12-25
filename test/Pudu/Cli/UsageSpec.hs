{-# LANGUAGE OverloadedStrings #-}

{-| @Test.Cli.UsageSpec — the help screen, command help and argument reports agree with one table -}
module Pudu.Cli.UsageSpec (usageProperties) where

import Data.Maybe (isJust)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Cli.Banner (renderHelp)
import Pudu.Cli.Usage
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

usageProperties :: [(String, IO Property)]
usageProperties =
  [ ("every command in the table has help and a row on the help screen", pure testTable)
  , ("command help lists forms and then options", pure testForms)
  , ("a misspelled command names the nearest one", pure testUnknownCommand)
  , ("an option is reported where only paths are taken", pure testUnknownOption)
  ]

testTable :: Property
testTable = conjoin
  ( [counterexample (Text.unpack name) (property (isJust (commandHelp name))) | row <- rows, name <- usageCommands row]
      <> [counterexample (Text.unpack (usageForm row)) (property (any (Text.isInfixOf (usageForm row)) screen)) | row <- rows]
  )
 where
  rows = concatMap snd usageSections
  screen = renderHelp False "0.0.0"

testForms :: Property
testForms = conjoin
  [ commandHelp "doc" === Just (Text.intercalate "\n"
      [ "  pudu doc [--json|--html] <file>...  generate searchable API documentation"
      , ""
      , "Options"
      , "  --json  print the index as JSON"
      , "  --html  print one searchable page"
      ])
  , commandHelp "lsp" === Just "  pudu lsp  speak the Language Server Protocol over stdio"
  , commandHelp "nothing" === Nothing
  ]

testUnknownCommand :: Property
testUnknownCommand = conjoin
  [ suggested "chekc" === "; did you mean 'check'?"
  , suggested "biuld" === "; did you mean 'build'?"
  , suggested "tests" === "; did you mean 'test'?"
  , suggested "frobnicate" === ""
  , suggested "" === ""
  , suggested "z" === ""
  , Text.takeWhile (/= '\n') (refusedCommand "expand") === "pudu expand: the arguments fit none of its forms"
  ]
 where
  suggested :: Text -> Text
  suggested name = Text.drop (Text.length ("pudu: unknown command '" <> name <> "'")) (Text.takeWhile (/= '\n') (refusedCommand name))

testUnknownOption :: Property
testUnknownOption = conjoin
  [ unknownOption "check" ["a.pudu", "--fast", "-x"] === Just "pudu check: unknown option '--fast'"
  , unknownOption "check" ["a.pudu", "-", "--", "dir/-x"] === Nothing
  , unknownOption "check" [] === Nothing
  ]
