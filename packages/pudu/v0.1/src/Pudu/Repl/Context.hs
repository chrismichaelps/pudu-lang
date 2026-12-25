{-| @Repl.Context.Module — what every command at the prompt needs -}
module Pudu.Repl.Context
  ( ReplContext (..)
  , adoptSession
  , refreshNames
  , say
  ) where

import Control.Monad.IO.Class (liftIO)
import Data.IORef (IORef, modifyIORef', readIORef, writeIORef)
import Data.Map.Strict (Map)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Eval.Context (EvaluationContext)
import Pudu.Repl.Complete (CompletionSource (..))
import Pudu.Repl.Held (Held)
import Pudu.Repl.Options (ReplOptions, ReplSettings)
import Pudu.Repl.Script (Pending)
import Pudu.Repl.Stopped (Run (..), Stops (..))
import Pudu.Repl.Session (Session, inspectSession, sessionVisibleNames)
import System.Console.Haskeline (InputT, outputStrLn)

{-| @Repl.Context.Value — the entry point's choices, the names completion
    offers, the settings the reader turned on, and the state that outlives one
    evaluation context: a file being read goes on after it loads a program. -}
data ReplContext = ReplContext
  { contextOptions :: !ReplOptions
  , contextVisible :: !(IORef CompletionSource)
  , contextSettings :: !(IORef ReplSettings)
  {-| The session as completion sees it, so asking what a receiver is uses the
      declarations the reader has actually made. -}
  , contextCurrent :: !(IORef Session)
  , contextUndo :: !(IORef [Session])
  {-| The last result, while no entry has named it. -}
  , contextHeld :: !(IORef (Maybe Held))
  , contextPending :: !(IORef [Pending])
  {-| The commands the reader defined, each with the function it applies. -}
  , contextMacros :: !(IORef (Map Text Text))
  {-| The last command as it was typed. -}
  , contextRepeat :: !(IORef (Maybe Text))
  , contextStops :: !(IORef Stops)
  , contextRuntime :: !EvaluationContext
  }

say :: Text -> InputT IO ()
say = outputStrLn . Text.unpack

{-| Completion asks the session what a receiver is, so it has to be the session
    the reader is in: a declaration made a moment ago offers its methods on the
    next line. -}
adoptSession :: ReplContext -> Session -> InputT IO ()
adoptSession context session = liftIO $ do
  refreshNames (contextVisible context) session
  stopped <- stopRun <$> readIORef (contextStops context)
  modifyIORef' (contextVisible context) $ \source ->
    source{sourceSessionNames = sourceSessionNames source <> foldMap runLocals stopped}
  writeIORef (contextCurrent context) session

{-| The names completion offers: whatever the session context declares. -}
refreshNames :: IORef CompletionSource -> Session -> IO ()
refreshNames visible session = do
  (resolution, _) <- inspectSession session
  writeIORef visible CompletionSource{sourceSessionNames = maybe [] sessionVisibleNames resolution}
