{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Pudu.Eval.HttpHeaders — `httpHeaderPairs(head)`: the header pairs of a
    request head every line of which `Std.Http.Message` takes whole, or none,
    which asks the caller to read the head itself. -}
module Pudu.Eval.HttpHeaders (callHttpHeaders) where

import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Unsafe as BSU
import Data.Char (isAlphaNum, isAscii, isSpace)
import Data.Int (Int32, Int64)
import qualified Data.Sequence as Seq
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Data.Word (Word8)
import Foreign.Marshal.Array (allocaArray, peekArray)
import Foreign.Ptr (Ptr, castPtr)
import Pudu.Eval.Env (Evaluator, abortAt)
import Pudu.Eval.Value (Value (..))
import Pudu.Source (Span)
import System.IO.Unsafe (unsafeDupablePerformIO)

foreign import ccall unsafe "pudu_vm_http_parse_headers"
  c_pudu_vm_http_parse_headers :: Ptr Word8 -> Int64 -> Ptr Int32 -> Int32 -> IO Int32

callHttpHeaders :: Span -> [Value] -> Evaluator Value
callHttpHeaders spanValue arguments = case arguments of
  [StrValue head'] ->
    let found = case fastPairs head' of
          Just ps -> ps
          Nothing -> maybe [] id (pairs head')
     in pure (ArrayValue (Seq.fromList [TupleValue [StrValue name, StrValue value] | (name, value) <- found]))
  _ -> abortAt (Just spanValue) "E7012" "wrong arguments for httpHeaderPairs" Nothing

fastPairs :: Text -> Maybe [(Text, Text)]
fastPairs head'
  | Text.null head' = Nothing
  | otherwise = unsafeDupablePerformIO $ do
      let raw = Encoding.encodeUtf8 head'
          maxPairs = 128 :: Int
      BSU.unsafeUseAsCStringLen raw $ \(srcPtr, srcLen) ->
        allocaArray (maxPairs * 4) $ \quadPtr -> do
          count <- c_pudu_vm_http_parse_headers (castPtr srcPtr) (fromIntegral srcLen) quadPtr (fromIntegral maxPairs)
          if count <= 0
            then pure Nothing
            else do
              quads <- peekArray (fromIntegral count * 4) quadPtr
              pure (Just (extract raw quads))
 where
  extract raw (nOff : nLen : vOff : vLen : rest) =
    let name = Encoding.decodeUtf8Lenient (ByteString.take (fromIntegral nLen) (ByteString.drop (fromIntegral nOff) raw))
        val  = Encoding.decodeUtf8Lenient (ByteString.take (fromIntegral vLen) (ByteString.drop (fromIntegral vOff) raw))
     in (name, val) : extract raw rest
  extract _ _ = []

pairs :: Text -> Maybe [(Text, Text)]
pairs head' = do
  let separator = if "\r\n" `Text.isInfixOf` head' then "\r\n" else "\n"
      raw = Text.splitOn separator head'
      lines' = if not (null raw) && Text.null (last raw) then init raw else raw
  found <- traverse field (filter (not . Text.null) (drop 1 lines'))
  if null found then Nothing else Just found
 where
  field line
    | Text.isPrefixOf " " line || Text.isPrefixOf "\t" line = Nothing
    | Text.any (\c -> c == '\r' || c == '\n') line = Nothing
    | otherwise = case Text.breakOn ":" line of
        (name, rest)
          | Text.null rest -> Nothing
          | token name -> Just (name, Text.dropAround isSpace (Text.drop 1 rest))
          | otherwise -> Nothing
  token name = not (Text.null name) && Text.all (\c -> (isAscii c && isAlphaNum c) || c `elem` ("!#$%&'*+-.^_`|~" :: String)) name
