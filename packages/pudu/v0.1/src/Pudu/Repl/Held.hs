{-| @Repl.Held.Module — names the last result `it` -}
module Pudu.Repl.Held
  ( Held (..)
  , heldFrom
  , heldName
  , heldSession
  , mentionsHeld
  , nameHeld
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Eval.Context (EvaluationContext)
import Pudu.Eval.Value (Value (UnitValue))
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Token (Keyword (..), TemplatePart (..), Token (..), TokenKind (..), symbolText)
import Pudu.Repl.Session
  ( EntryResult (..)
  , Produced (..)
  , Session (..)
  , insertStatement
  , submitProduced
  )
import Pudu.Source (SourceName (SourceName), newSource)

{-| @Repl.Held.Value — an expression, and what it evaluated to and where -}
data Held = Held
  { heldText :: !Text
  , heldProduced :: !Produced
  }

{-| The name the last result answers to. -}
heldName :: Text
heldName = "it"

{-| What an accepted entry leaves to be named. An entry that is the name alone
    leaves what was already there. -}
heldFrom :: Text -> EntryResult -> Maybe Held
heldFrom entry result = case (resultValue result, resultType result) of
  (Just UnitValue, _) -> Nothing
  (Just value, Just typeValue)
    | resultAccepted result, Text.strip entry /= heldName ->
        Just (Held (Text.strip entry)
          (Produced typeValue value (length (sessionStatements (resultSession result)))))
  _ -> Nothing

{-| Whether an entry reads the last result: the name as a word of its own, not
    the member of something, not inside a string, and not where a name is
    declared: after `let` or `var`, or before a `:`. -}
mentionsHeld :: Text -> IO Bool
mentionsHeld entry
  | not (heldName `Text.isInfixOf` entry) = pure False
  | otherwise = do
      source <- newSource (SourceName "<interactive>") entry
      pure (readsHeld (lexTokens (lexSource source)))
 where
  readsHeld tokens =
    let kinds = map tokenKind tokens
     in any isRead (zip3 (EndOfFile : kinds) kinds (drop 1 kinds <> [EndOfFile]))
  isRead (before, kind, after) = case kind of
    Identifier name -> name == heldName && not (isSymbol "." before || isBinder before || isSymbol ":" after)
    TemplateLiteral parts -> or [readsHeld held | TemplateHole _ held <- parts]
    _ -> False
  isBinder kind = kind `elem` [Keyword KwLet, Keyword KwVar]
  isSymbol text kind = case kind of
    Symbol symbol -> symbolText symbol == text
    _ -> False

heldStatement :: Held -> Text
heldStatement held = "let " <> heldName <> " = " <> heldText held

{-| The session with the last result named, for a question that evaluates
    nothing. -}
heldSession :: Held -> Session -> Session
heldSession held = snd . insertStatement (producedAfter (heldProduced held)) (heldStatement held)

{-| Name the last result in the session and in the values it retains. -}
nameHeld :: EvaluationContext -> (Session -> IO ()) -> Session -> Held -> IO EntryResult
nameHeld context publish session held =
  submitProduced context publish session heldName (heldProduced held) (heldStatement held)
