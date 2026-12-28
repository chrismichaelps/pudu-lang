{-# LANGUAGE OverloadedStrings #-}

{-| @Pudu.Cli.Usage — the commands, their forms and their options, in one table -}
module Pudu.Cli.Usage
  ( UsageRow (..)
  , commandHelp
  , refusedCommand
  , unknownOption
  , usageSections
  ) where

import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text

{-| One line of the help screen. A row that shows several commands belongs to
    each of them. -}
data UsageRow = UsageRow
  { usageCommands :: ![Text]
  , usageForm :: !Text
  , usageSummary :: !Text
  }
  deriving stock (Eq, Show)

{-| Every command, grouped as the help screen shows them. -}
usageSections :: [(Text, [UsageRow])]
usageSections =
  [ ("Run & Build",
      [ UsageRow ["repl"] "pudu [repl] [file]" "start the puduci interactive session"
      , UsageRow ["check"] "pudu check <file>..." "compile files and report diagnostics"
      , UsageRow ["run"] "pudu run [--confined|--watch] <file>" "compile and execute main"
      , UsageRow ["build"] "pudu build <file> [-o name]" "write a standalone bundled executable"
      , UsageRow ["build"] "pudu build <file> --native" "compile to a native C11 executable"
      , UsageRow ["build"] "pudu build <file> --native --target <platform>" "static library for an iOS host application"
      , UsageRow ["build"] "pudu build <file> --runtime <path>" "attach to another runtime of the same version"
      , UsageRow ["doctor"] "pudu doctor --native" "report the native toolchain against the platform ledger"
      , UsageRow ["prepare"] "pudu prepare [<program>...]" "check the library ahead of the programs using it"
      , UsageRow ["test"] "pudu test [path]..." "discover and execute test fixtures"
      , UsageRow ["test"] "pudu test --since <revision>" "test the workspace packages a change reaches"
      , UsageRow ["test"] "pudu test --rerun [--jobs <count>]" "run suites whose passing result is remembered too"
      , UsageRow ["explain"] "pudu explain <file>" "run a program and report execution cost"
      ])
  , ("Desktop",
      [ UsageRow ["desktop"] "pudu desktop init <dir>" "scaffold a new Pudu Desktop WebView app"
      , UsageRow ["desktop"] "pudu desktop dev" "run with hot reload, CSS swap & DevTools"
      , UsageRow ["desktop"] "pudu desktop types" "generate strict TypeScript IPC bindings"
      , UsageRow ["desktop"] "pudu desktop build | bundle" "package .app, .dmg, .deb, .rpm, AppImage, NSIS, MSI"
      , UsageRow ["desktop"] "pudu desktop keygen|sign|delta|manifest" "sign and publish Ed25519 delta updates"
      ])
  , ("Packages & Release",
      [ UsageRow ["init"] "pudu init [path] [--lib]" "initialize an application or library"
      , UsageRow ["install", "uninstall"] "pudu install | uninstall" "manage pudu.toml & pudu.lock dependencies"
      , UsageRow ["update", "upgrade"] "pudu update | upgrade" "refresh or raise locked dependencies"
      , UsageRow ["deps", "tree"] "pudu deps | tree" "list dependencies or render dependency tree"
      , UsageRow ["login", "logout", "whoami"] "pudu login | logout | whoami" "manage GitHub release identity"
      , UsageRow ["release"] "pudu release <version>" "tag and publish a package release"
      ])
  , ("Tools & Docs",
      [ UsageRow ["fmt"] "pudu fmt [--check|--stdout] <path>..." "format Pudu source files"
      , UsageRow ["lint"] "pudu lint [--json|--fix] <path>..." "analyze Pudu files or directories"
      , UsageRow ["doc"] "pudu doc [--json|--html] <file>..." "generate searchable API documentation"
      , UsageRow ["search"] "pudu search <query> [file]..." "search published packages or type shapes"
      , UsageRow ["expand"] "pudu expand <file>" "print derive-generated implementations"
      , UsageRow ["api"] "pudu api --json <file>..." "emit public API identities"
      , UsageRow ["lsp"] "pudu lsp" "speak the Language Server Protocol over stdio"
      , UsageRow ["version", "help"] "pudu version | help" "print version or this help screen"
      ])
  ]

{-| What each option of a command does. -}
commandOptions :: Map.Map Text [(Text, Text)]
commandOptions = Map.fromList
  [ ("run",
      [ ("--confined", "refuse the program access to the host")
      , ("--watch", "run again when a source changes")
      , ("--watch --also <path>", "also watch another file or directory")
      , ("--native", "compile to a native executable first")
      ])
  , ("build",
      [ ("-o <name>", "the file to write")
      , ("--native", "compile the program itself instead of bundling it")
      , ("--target <platform>", "the platform to build for")
      , ("--runtime <path>", "the runtime to attach the program to")
      , ("--emit-c <path>", "also write the C11 unit; needs --native")
      , ("--app", "build an application; needs --native and --target")
      , ("--json", "report progress as JSON lines")
      ])
  , ("fmt",
      [ ("--check", "change nothing and fail when a file is not formatted")
      , ("--stdout", "print the formatted text instead of writing it")
      ])
  , ("lint",
      [ ("--json", "report as JSON")
      , ("--fix", "apply the fixes that are safe")
      , ("--allow <code>", "leave out one warning")
      ])
  , ("doc", [("--json", "print the index as JSON"), ("--html", "print one searchable page")])
  , ("init",
      [ ("--lib", "initialize a library")
      , ("--mobile", "initialize an iOS and Android application")
      , ("--plugin", "initialize a native plugin")
      , ("--name <name>", "the package name")
      ])
  , ("api",
      [ ("--json", "print the identities as JSON")
      , ("check --baseline <file>", "compare against earlier identities")
      ])
  , ("install", packageOptions)
  , ("uninstall", packageOptions)
  , ("update", packageOptions)
  , ("upgrade", packageOptions)
  , ("login", [("--token <token>", "use this token"), ("--private", "ask for access to private repositories")])
  , ("release", [("--notes <text>", "the release notes")])
  ]
 where
  packageOptions =
    [ ("--offline", "use only what is already downloaded")
    , ("--locked", "fail when pudu.lock would change")
    , ("--quiet", "print errors only")
    , ("--verbose", "print every step")
    ]

{-| The forms of a command and then its options, or nothing for a name that is
    not in the table. -}
commandHelp :: Text -> Maybe Text
commandHelp command = case formsOf command of
  [] -> Nothing
  forms -> Just (Text.intercalate "\n" (columns forms <> options))
 where
  options = case Map.lookup command commandOptions of
    Just described -> "" : "Options" : columns described
    Nothing -> []

formsOf :: Text -> [(Text, Text)]
formsOf command =
  [ (usageForm row, usageSummary row)
  | (_, rows) <- usageSections, row <- rows, command `elem` usageCommands row
  ]

columns :: [(Text, Text)] -> [Text]
columns rows = ["  " <> Text.justifyLeft width ' ' left <> "  " <> right | (left, right) <- rows]
 where
  width = maximum (0 : map (Text.length . fst) rows)

{-| The report for arguments no command takes. A known command is shown with
    its forms; any other name with the nearest command when a single slip
    separates them. -}
refusedCommand :: Text -> Text
refusedCommand name = case commandHelp name of
  Just help -> "pudu " <> name <> ": the arguments fit none of its forms\n" <> help
  Nothing -> "pudu: unknown command '" <> name <> "'" <> suggestion <> "\n'pudu help' lists every command"
 where
  suggestion = case sortOn fst [(distance name known, known) | known <- commandNames] of
    (apart, known) : _ | apart <= furthestSlip, apart < Text.length name -> "; did you mean '" <> known <> "'?"
    _ -> ""

{-| How many letters a misspelling may differ by and still name a command. -}
furthestSlip :: Int
furthestSlip = 2

commandNames :: [Text]
commandNames = concat [usageCommands row | (_, rows) <- usageSections, row <- rows]

{-| The fewest single-letter insertions, removals and replacements between two
    words. -}
distance :: Text -> Text -> Int
distance left right = last (Text.foldl' step [0 .. Text.length right] left)
 where
  step previous letter = case previous of
    corner : above -> scanl (cell letter) (corner + 1) (zip3 (Text.unpack right) previous above)
    [] -> []
  cell letter beside (other, diagonal, over)
    | letter == other = diagonal
    | otherwise = 1 + minimum [beside, diagonal, over]

{-| The report for the first argument written as an option where a command
    takes only paths. A dash alone, and two alone, are not options. -}
unknownOption :: Text -> [Text] -> Maybe Text
unknownOption command arguments = case filter option arguments of
  found : _ -> Just ("pudu " <> command <> ": unknown option '" <> found <> "'")
  [] -> Nothing
 where
  option argument = "-" `Text.isPrefixOf` argument && Text.any (/= '-') argument
