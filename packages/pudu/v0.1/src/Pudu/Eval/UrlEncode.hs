{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Pudu.Eval.UrlEncode — `urlEncodeComponent(text)`: each UTF-8 byte that is
    not a letter, a digit, or one of `- _ . ~` written as `%XX` in upper-case
    hex, as `Std.Url.encodeComponent` answers. -}
module Pudu.Eval.UrlEncode (callUrlEncode) where

import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Internal as BSI
import qualified Data.ByteString.Unsafe as BSU
import Data.Int (Int64)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Data.Word (Word8)
import Foreign.Ptr (Ptr, castPtr)
import Pudu.Eval.Env (Evaluator, abortAt)
import Pudu.Eval.Value (Value (..))
import Pudu.Source (Span)
import System.IO.Unsafe (unsafeDupablePerformIO)

foreign import ccall unsafe "pudu_vm_url_encode"
  c_pudu_vm_url_encode :: Ptr Word8 -> Int64 -> Ptr Word8 -> Int64 -> IO Int64

callUrlEncode :: Span -> [Value] -> Evaluator Value
callUrlEncode spanValue arguments = case arguments of
  [StrValue text] -> pure (StrValue (encodeComponent text))
  _ -> abortAt (Just spanValue) "E7012" "wrong arguments for urlEncodeComponent" Nothing

encodeComponent :: Text -> Text
encodeComponent text
  | Text.null text = text
  | otherwise = unsafeDupablePerformIO $ do
      let raw = Encoding.encodeUtf8 text
      BSU.unsafeUseAsCStringLen raw $ \(srcPtr, srcLen) -> do
        let cap = srcLen * 3
        encoded <- BSI.createUptoN cap $ \dstPtr -> do
          written <- c_pudu_vm_url_encode (castPtr srcPtr) (fromIntegral srcLen) dstPtr (fromIntegral cap)
          pure (if written < 0 then 0 else fromIntegral written)
        if ByteString.null encoded
          then pure text
          else pure (Encoding.decodeUtf8Lenient encoded)
