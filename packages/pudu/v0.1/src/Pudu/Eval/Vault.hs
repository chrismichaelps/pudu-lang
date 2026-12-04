{-# LANGUAGE ForeignFunctionInterface #-}

{-| @Eval.Vault — in-process OS credential store bridge -}
module Pudu.Eval.Vault
  ( vaultAvailable
  , vaultStore
  , vaultRead
  , vaultDelete
  ) where

import Control.Exception (displayException)
import qualified Data.ByteString as Bytes
import Data.Int (Int32, Int64)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as TextEncoding
import Data.Word (Word8)
import Foreign.C.String (CString)
import Foreign.C.Types (CSize (..))
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (Ptr, castPtr, nullPtr)
import Pudu.Eval.Io (IoOutcome (..), trySynchronous)

vaultAvailable :: IO (IoOutcome Bool)
vaultAvailable = guarded (IoDone . (/= 0) <$> cVaultAvailable)

vaultStore :: Text -> Text -> Text -> IO (IoOutcome ())
vaultStore service account secret = guarded $
  Bytes.useAsCString (TextEncoding.encodeUtf8 service) $ \cSvc ->
    Bytes.useAsCString (TextEncoding.encodeUtf8 account) $ \cAcct ->
      Bytes.useAsCStringLen (TextEncoding.encodeUtf8 secret) $ \(cSec, secLen) -> do
        status <- cVaultStore cSvc cAcct (castPtr cSec) (fromIntegral secLen)
        pure (classifyUnit status "could not store secret")

vaultRead :: Text -> Text -> IO (IoOutcome Text)
vaultRead service account = guarded $
  Bytes.useAsCString (TextEncoding.encodeUtf8 service) $ \cSvc ->
    Bytes.useAsCString (TextEncoding.encodeUtf8 account) $ \cAcct -> do
      needed <- cVaultRead cSvc cAcct nullPtr 0
      if needed < 0
        then pure (classifyError (fromIntegral needed) "could not read secret")
        else if needed == 0
          then pure (IoDone Text.empty)
          else allocaBytes (fromIntegral needed) $ \buf -> do
            copied <- cVaultRead cSvc cAcct buf (fromIntegral needed)
            if copied < 0
              then pure (classifyError (fromIntegral copied) "could not read secret")
              else do
                bs <- Bytes.packCStringLen (castPtr buf, fromIntegral (min copied needed))
                pure (IoDone (TextEncoding.decodeUtf8Lenient bs))

vaultDelete :: Text -> Text -> IO (IoOutcome ())
vaultDelete service account = guarded $
  Bytes.useAsCString (TextEncoding.encodeUtf8 service) $ \cSvc ->
    Bytes.useAsCString (TextEncoding.encodeUtf8 account) $ \cAcct -> do
      status <- cVaultDelete cSvc cAcct
      pure (classifyUnit status "could not delete secret")

classifyUnit :: Int32 -> Text -> IoOutcome ()
classifyUnit 0 _ = IoDone ()
classifyUnit code detail = classifyError code detail

classifyError :: Int32 -> Text -> IoOutcome a
classifyError (-1) detail = IoFailed ("not-found: " <> detail)
classifyError (-2) detail = IoFailed ("unavailable: " <> detail)
classifyError _ detail = IoFailed ("failed: " <> detail)

guarded :: IO (IoOutcome a) -> IO (IoOutcome a)
guarded action = do
  outcome <- trySynchronous action
  pure $ case outcome of
    Right answer -> answer
    Left problem -> IoFailed ("failed: " <> Text.pack (displayException problem))

foreign import ccall safe "pudu_vault_available"
  cVaultAvailable :: IO Int32

foreign import ccall safe "pudu_vault_store"
  cVaultStore :: CString -> CString -> Ptr Word8 -> CSize -> IO Int32

foreign import ccall safe "pudu_vault_read"
  cVaultRead :: CString -> CString -> Ptr Word8 -> CSize -> IO Int64

foreign import ccall safe "pudu_vault_delete"
  cVaultDelete :: CString -> CString -> IO Int32
