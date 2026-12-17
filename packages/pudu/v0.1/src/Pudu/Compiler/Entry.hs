{-| @Program.Compiler.Entry — what makes a checked module a program.

    A module is complete without an entry: it checks, formats and imports as a
    library. Only a command that executes a module asks whether it is a
    program, and every such command asks here, so the interpreter, the native
    build and the test runner refuse the same modules with the same words. -}
module Pudu.Compiler.Entry
  ( entryName
  , entryRefusals
  ) where

import Data.Text (Text)
import Pudu.Diagnostic (Diagnostic, Severity (Error), diagnostic, mkDiagnosticCode, withHelp)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (FunctionDeclaration), Function (..), Module (..) )
import Pudu.Source (Span)

{-| The function a program starts from. -}
entryName :: Text
entryName = "main"

{-| Why a checked module cannot be run; empty when it is a program.

    Two entries are refused by name resolution as a duplicate declaration and a
    `const main` by the constant naming rule, so neither is repeated here. -}
entryRefusals :: Module -> [Diagnostic]
entryRefusals moduleValue = case entries of
  [] -> [missing]
  found -> concatMap parameterRefusal found
 where
  entries =
    [ function
    | Located _ (FunctionDeclaration function) <- moduleDeclarations moduleValue
    , locatedValue (functionName function) == entryName ]
  name = moduleNameText (locatedValue (moduleName moduleValue))
  missing =
    refusal "E2020" (locatedSpan (moduleName moduleValue))
      (name <> " has no main function, so there is nothing to run")
      ("add `fn main()`, or import " <> name <> " from a module that has one")
  parameterRefusal function
    | null (functionParameters function) = []
    | otherwise =
        [ refusal "E2021" (locatedSpan (functionName function))
            "main takes no parameters"
            "read command-line arguments through Std.Env" ]

refusal :: Text -> Span -> Text -> Text -> Diagnostic
refusal code spanValue message help = case built of
  Just value -> value
  Nothing -> error ("Pudu.Compiler.Entry: " <> show code <> " is not a well-formed diagnostic")
 where
  built = do
    validCode <- mkDiagnosticCode code
    withHelp help <$> diagnostic validCode Error spanValue message
