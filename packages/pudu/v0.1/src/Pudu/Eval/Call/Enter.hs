{-| @Pudu.Eval.Call.Enter.Module — running a prepared body with its arguments in place -}
module Pudu.Eval.Call.Enter
  ( Entry
  , enterGiven
  , enterWith
  , entersDirectly
  , entryOf
  , strayTransfer
  ) where

import Data.IORef (newIORef)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Data.Text (Text)
import GHC.IOArray (IOArray, newIOArray, unsafeWriteIOArray)
import Pudu.Diagnostic (Call (..), withCall)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), Unwind (..), abortAt, callLimit, envDropValue, envTally)
import Pudu.Eval.State (Prepared (..))
import Pudu.Eval.Value (Captured (..), Closure (..), Frame (..), Value (..))
import Pudu.Source (Span)

{-| What entering one function needs, settled before any argument exists. -}
data Entry = Entry
  { entryName :: !Text
  , entryLayout :: !(Map Text Int)
  , entryCaptured :: !Captured
  {-| Type witnesses, which the body reads by name. -}
  , entryWitnesses :: Map Text Value
  , entryCode :: !(Evaluator Value)
  }

{-| Whether this run may enter a function directly now. A run that drops values
    or counts its work, and a call at the depth limit, take the general path. -}
entersDirectly :: Env -> Bool
{-# INLINE entersDirectly #-}
entersDirectly env = isNothing (envDropValue env) && isNothing (envTally env) && envDepth env <= callLimit

{-| How a closure is entered with this many arguments, its receiver included,
    when its body was prepared for exactly that many. -}
entryOf :: Closure -> Prepared -> Int -> Maybe Entry
entryOf closure prepared given = case (preparedArity prepared, preparedLayout prepared, closureCaptured closure) of
  (Just arity, Just layout, Just captured)
    | arity == given -> Just Entry
        { entryName = closureName closure
        , entryLayout = layout
        , entryCaptured = captured
        , entryWitnesses = Map.fromList (closureWitnesses closure)
        , entryCode = preparedCode prepared
        }
  _ -> Nothing

{-| Enter with the arguments the codes answer, each written to its position as
    it is evaluated. -}
enterWith :: Entry -> Maybe Span -> [Evaluator Value] -> Env -> IO (Eval Value)
enterWith entry callSpan codes started = do
  slots <- freshSlots entry
  let fill position remaining env = case remaining of
        [] -> runEntry entry callSpan slots env
        Evaluator code : rest -> do
          outcome <- code env
          case outcome of
            Done value next -> unsafeWriteIOArray slots position value >> fill (position + 1) rest next
            stopped -> pure stopped
  fill 0 codes started

{-| Enter with arguments already evaluated. -}
enterGiven :: Entry -> Maybe Span -> [Value] -> Env -> IO (Eval Value)
enterGiven entry callSpan values env = do
  slots <- freshSlots entry
  let fill _ [] = pure ()
      fill position (value : rest) = unsafeWriteIOArray slots position value >> fill (position + 1) rest
  fill (0 :: Int) values
  runEntry entry callSpan slots env

freshSlots :: Entry -> IO (IOArray Int Value)
freshSlots entry = newIOArray (0, max 0 (Map.size (entryLayout entry) - 1)) UnitValue

{-| Run the body in its own frame over what the function captured, then put the
    caller's frames, slots and depth back. -}
runEntry :: Entry -> Maybe Span -> IOArray Int Value -> Env -> IO (Eval Value)
runEntry entry callSpan slots env = do
  extra <- newIORef (entryWitnesses entry)
  let captured = entryCaptured entry
      Evaluator code = entryCode entry
      call = Call (entryName entry) callSpan
      returned next = next
        { envFrames = envFrames env
        , envFrameCount = envFrameCount env
        , envModuleDepth = envModuleDepth env
        , envDepth = envDepth env
        , envSlots = envSlots env
        }
  outcome <- code env
    { envFrames = SlotFrame (entryLayout entry) slots extra : capturedEnvironment captured
    , envFrameCount = capturedFrameCount captured + 1
    , envModuleDepth = capturedModuleDepth captured
    , envDepth = envDepth env + 1
    , envSlots = Just slots
    }
  case outcome of
    Done value next -> pure (Done value (returned next))
    Unwound (ReturnUnwind value) next -> pure (Done value (returned next))
    Unwound _ next -> do
      let Evaluator refuse = strayTransfer callSpan
      refused <- refuse (returned next)
      pure $ case refused of
        Aborted stop -> Aborted (withCall call stop)
        other -> other
    Aborted stop -> pure (Aborted (withCall call stop))

{-| A `break` or `continue` that reached the edge of a function. -}
strayTransfer :: Maybe Span -> Evaluator Value
strayTransfer callSpan =
  abortAt callSpan "E7006" "break or continue outside a loop"
    (Just "use break and continue inside while, loop, or for")
