{-| @Program.Foreign.Live — the host functions of a mobile program in a live run

    The application that draws is on a simulator, emulator or device; these
    functions hold the program's end of the connection to it. -}
module Pudu.Foreign.Live (liveSymbol) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Foreign.Ptr (FunPtr, Ptr, castFunPtrToPtr)
import System.Environment (lookupEnv)

foreign import ccall "&pudu_live_apply" c_apply :: FunPtr (IO ())
foreign import ccall "&pudu_live_wait" c_wait :: FunPtr (IO ())
foreign import ccall "&pudu_live_event_detail" c_detail :: FunPtr (IO ())
foreign import ccall "&pudu_live_event_word_count" c_wordCount :: FunPtr (IO ())
foreign import ccall "&pudu_live_event_word" c_word :: FunPtr (IO ())
foreign import ccall "&pudu_live_event_text" c_text :: FunPtr (IO ())

{-| The address answering a host symbol, when `PUDU_LIVE` names a screen. -}
liveSymbol :: Text -> IO (Maybe (Ptr ()))
liveSymbol symbol = case Map.lookup symbol liveSymbols of
  Nothing -> pure Nothing
  Just address -> fmap (const address) <$> lookupEnv "PUDU_LIVE"

liveSymbols :: Map.Map Text (Ptr ())
liveSymbols = Map.fromList
  [ ("pudu_ui_apply", castFunPtrToPtr c_apply)
  , ("pudu_ui_wait", castFunPtrToPtr c_wait)
  , ("pudu_ui_event_detail", castFunPtrToPtr c_detail)
  , ("pudu_ui_event_word_count", castFunPtrToPtr c_wordCount)
  , ("pudu_ui_event_word", castFunPtrToPtr c_word)
  , ("pudu_ui_event_text", castFunPtrToPtr c_text)
  ]
