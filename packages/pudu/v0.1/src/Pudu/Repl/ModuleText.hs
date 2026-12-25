{-| @Repl.ModuleText.Module — an imported module's text, by its name -}
module Pudu.Repl.ModuleText
  ( ModuleText (..)
  , moduleTextsOf
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.Compiler.Program (ProgramResult (..))
import Pudu.Frontend.Syntax.Name (moduleNameText)
import Pudu.Source (Source, sourceName, sourceText)

data ModuleText = ModuleText
  { textModule :: !Text
  , textSource :: !Source
  }
  deriving stock (Show)

{-| Two are the same when the same file said the same, whichever reading of it
    each came from. -}
instance Eq ModuleText where
  left == right =
    textModule left == textModule right
      && sourceName (textSource left) == sourceName (textSource right)
      && sourceText (textSource left) == sourceText (textSource right)

{-| Every module a program imports. Two programs with the same texts link the
    same dependencies. -}
moduleTextsOf :: ProgramResult -> [ModuleText]
moduleTextsOf program =
  [ ModuleText (moduleNameText name) source
  | (name, source) <- Map.toList (programNamedSources program)
  , Just name /= programRoot program
  ]
