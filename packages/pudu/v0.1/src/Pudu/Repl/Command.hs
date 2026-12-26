{-| @Repl.Command.Module — parses the colon command vocabulary -}
module Pudu.Repl.Command
  ( Command (..)
  , Entry (..)
  , commandHelp
  , commandNames
  , commandNamed
  , commandNear
  , parseEntry
  ) where

import Data.List (find)
import Data.Text (Text)
import qualified Data.Text as Text

{-| @Repl.Command.Value — the closed set of colon commands -}
data Command
  = Help
  | Quit
  | Load !Text
  | Reload
  | Reset
  | ClearScreen
  | Undo
  | Save !Text
  | TimeExpr !Text
  | History
  | Browse !(Maybe Text)
  | Edit !(Maybe Text)
  | ShowType !Text
  | ShowTokens !Text
  | ShowAst !Text
  | ShowContext
  | ShowInfo !Text
  | ShowKind !Text
  | ShowInstances !Text
  | ShowSetting !Text
  | ClearSetting !Text
  | ShowState !Text
  | ShowDoc !Text
  | Search !Text
  | RunShell !Text
  | ChangeDirectory !Text
  | RunScript !Text
  | Define !Text
  | Undefine !Text
  | RunProduced !Text
  | RunMain !Text
  | ListSource !Text
  | ShowUses !Text
  | TrustDirectory
  | UntrustDirectory
  | RepeatLast
  | BeginBlock
  | EndBlock
  | Unknown !Text
  deriving stock (Eq, Show)

{-| @Repl.Command.Entry — one line is either a command or program input -}
data Entry
  = CommandEntry !Command
  | SourceEntry !Text
  | BlankEntry
  deriving stock (Eq, Show)

{-| Parse one input line. A leading `:` introduces a command; everything else is
    program text. Command names may be abbreviated to any unambiguous prefix,
    matching the one-letter forms a prompt reader already expects. -}
parseEntry :: Text -> Entry
parseEntry raw
  | Text.null trimmed = BlankEntry
  | isCommentLine trimmed = BlankEntry
  | trimmed == ":{" = CommandEntry BeginBlock
  | trimmed == ":}" = CommandEntry EndBlock
  | trimmed == ":" = CommandEntry RepeatLast
  | Just command <- Text.stripPrefix ":!" trimmed = CommandEntry (RunShell (Text.strip command))
  | Text.isPrefixOf ":" trimmed = CommandEntry (parseCommand (Text.drop 1 trimmed))
  | otherwise = SourceEntry raw
 where
  trimmed = Text.strip raw
  isCommentLine text =
    (Text.isPrefixOf "//" text && not (Text.isPrefixOf "///" text)
      && not (Text.any (\c -> c == '\n' || c == '\r') text))
    || isClosedBlockComment text
  isClosedBlockComment text =
    Text.isPrefixOf "/*" text && Text.isSuffixOf "*/" text
      && not (Text.any (\c -> c == '\n' || c == '\r') text)

parseCommand :: Text -> Command
parseCommand body = case commandNamed name of
  Nothing -> Unknown name
  Just canonical -> build canonical (Text.strip argument)
 where
  (name, argument) = Text.break isSpace (Text.strip body)
  isSpace character = character == ' ' || character == '\t'

build :: Text -> Text -> Command
build canonical argument = case canonical of
  "help" -> Help
  "quit" -> Quit
  "exit" -> Quit
  "load" -> Load argument
  "reload" -> Reload
  "reset" -> Reset
  "clear" -> ClearScreen
  "undo" -> Undo
  "save" -> Save argument
  "time" -> TimeExpr argument
  "history" -> History
  "browse" -> Browse (if Text.null argument then Nothing else Just argument)
  "edit" -> Edit (if Text.null argument then Nothing else Just argument)
  "type" -> ShowType argument
  "tokens" -> ShowTokens argument
  "ast" -> ShowAst argument
  "context" -> ShowContext
  "env" -> ShowContext
  "info" -> ShowInfo argument
  "kind" -> ShowKind argument
  "instances" -> ShowInstances argument
  "set" -> ShowSetting argument
  "unset" -> ClearSetting argument
  "show" -> ShowState argument
  "doc" -> ShowDoc argument
  "search" -> Search argument
  "cd" -> ChangeDirectory argument
  "script" -> RunScript argument
  "def" -> Define argument
  "undef" -> Undefine argument
  "cmd" -> RunProduced argument
  "main" -> RunMain argument
  "list" -> ListSource argument
  "uses" -> ShowUses argument
  "trust" -> TrustDirectory
  "untrust" -> UntrustDirectory
  _ -> Unknown canonical

{-| An abbreviation resolves to the first command that it prefixes, so the
    established one-letter forms stay stable as commands are added. An exact
    spelling always wins over a prefix. -}
commandNamed :: Text -> Maybe Text
commandNamed typed
  | Text.null typed = Nothing
  | typed == "?" = Just "help"
  | typed `elem` commandNames = Just typed
  | otherwise = case filter (Text.isPrefixOf typed) commandNames of
      first : _ -> Just first
      [] -> Nothing

{-| The command one slip away from a spelling that names none: a letter wrong,
    missing or added, or two neighbours exchanged. -}
commandNear :: Text -> Maybe Text
commandNear typed
  | Text.length typed < shortestSlip = Nothing
  | otherwise = find (oneSlipApart typed) commandNames

{-| A shorter spelling is one slip from too many commands to name one. -}
shortestSlip :: Int
shortestSlip = 3

oneSlipApart :: Text -> Text -> Bool
oneSlipApart left right = case (Text.unpack leftMiddle, Text.unpack rightMiddle) of
  ([a, b], [c, d]) -> a == d && b == c
  (a, b) -> length a <= 1 && length b <= 1
 where
  (leftRest, rightRest) = maybe (left, right) (\(_, a, b) -> (a, b)) (Text.commonPrefixes left right)
  (leftMiddle, rightMiddle) = case Text.commonPrefixes (Text.reverse leftRest) (Text.reverse rightRest) of
    Just (_, a, b) -> (Text.reverse a, Text.reverse b)
    Nothing -> (leftRest, rightRest)

{-| Order is priority: the first command an abbreviation prefixes wins. -}
commandNames :: [Text]
commandNames =
  [ "quit", "help", "load", "reload", "reset"
  , "type", "info", "kind", "instances"
  , "doc", "search"
  , "tokens", "ast", "browse", "context", "edit", "env", "exit"
  , "clear", "undo", "save", "time", "history"
  , "show", "set", "unset"
  , "list", "uses", "main", "script", "cd", "cmd", "def", "undef", "trust", "untrust"
  ]

commandHelp :: [(Text, Text)]
commandHelp =
  [ (":help, :?", "show this message")
  , (":quit, :exit", "leave the session (or type exit / quit)")
  , (":load <file>", "compile a file and use it as the session context")
  , (":reload", "recompile the loaded file")
  , (":reset", "forget every binding and declaration entered here")
  , (":undo", "revert the last accepted binding, declaration, or import")
  , (":clear", "clear the terminal screen without resetting the session")
  , (":save <file>", "export the session as a runnable .pudu module")
  , (":time <expr>", "evaluate an expression and report elapsed time and heap")
  , (":history", "list accepted imports, declarations, and bindings in order")
  , (":browse [module]", "list what a module or the session exports")
  , (":edit [file]", "open an editor and reload on exit")
  , (":context, :env", "show the declarations and bindings currently in scope")
  , (":type <expr>", "report the type of an expression")
  , (":info <name>", "show how a name is declared and what implements it")
  , (":kind <type>", "show how many type arguments a type takes")
  , (":instances <type>", "list the traits implemented for a type")
  , (":set +t", "print the type after each result; :unset +t stops")
  , (":set +s", "print how long each entry took; :unset +s stops")
  , (":set +trunc", "truncate large collections; :unset +trunc shows full")
  , (":set", "show the settings and what they hold")
  , (":set prompt <text>", "change the prompt; continuation, editor and args are set the same way")
  , (":show <topic>", "bindings, declarations, imports, or settings")
  , (":doc <name>", "show a name's documentation and inferred type")
  , (":search <query>", "find a name, or a type such as Array[a] -> a")
  , (":tokens <text>", "show the token stream for one line")
  , (":ast <text>", "show the parsed structure of one line")
  , (":list [name|line]", "show the source of a declaration, or around a line")
  , (":uses <name>", "list the lines of the file and the session that use a name")
  , (":main [args]", "run the program's main with these arguments")
  , (":script <file>", "read a file's lines as if they were typed here")
  , (":cmd <expr>", "evaluate a text and read its lines as if they were typed here")
  , (":def <name> <fn>", "define a command from a function of its argument; :undef removes it")
  , (":cd <directory>", "change the working directory")
  , (":! <command>", "run a shell command")
  , (":", "repeat the last command")
  , (":trust, :untrust", "allow this directory's .puducirc to run, or stop allowing it")
  , (":{ ... :}", "enter a multi-line block")
  ]
