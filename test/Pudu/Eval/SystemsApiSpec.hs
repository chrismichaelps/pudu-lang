{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Test.Eval.SystemsApiSpec — live C ABI oracle, binary-search symbol lookup,
    overflow-checked arithmetic, MMIO alignment guards, and C11 atomics for
    the built-in native systems shim (`cbits/pudu_sys.c`). -}
module Pudu.Eval.SystemsApiSpec (testSystemsApiAbiAndGuards) where

import Data.Int (Int32, Int64)
import Data.Word (Word32, Word64)
import Foreign.C.String (CString, withCString)
import Foreign.C.Types (CChar, CDouble, CFloat, CInt, CLLong, CLong, CPtrdiff, CShort, CSize)
import Foreign.Marshal.Alloc (alloca, allocaBytesAligned)
import Foreign.Ptr (FunPtr, Ptr, castPtrToFunPtr, nullPtr, ptrToWordPtr)
import Foreign.Storable (alignment, peek, sizeOf)
import Test.QuickCheck (Property, ioProperty)

foreign import ccall unsafe "pudu_sys_symbol"
  c_pudu_sys_symbol :: CString -> IO (Ptr ())

foreign import ccall unsafe "dynamic"
  mkSizeof :: FunPtr (Int32 -> IO Int64) -> Int32 -> IO Int64

foreign import ccall unsafe "dynamic"
  mkAlignof :: FunPtr (Int32 -> IO Int64) -> Int32 -> IO Int64

foreign import ccall unsafe "dynamic"
  mkCkd :: FunPtr (Int64 -> Int64 -> Ptr Int64 -> IO Int32) -> Int64 -> Int64 -> Ptr Int64 -> IO Int32

foreign import ccall unsafe "dynamic"
  mkMmioRead32 :: FunPtr (Word64 -> IO Word32) -> Word64 -> IO Word32

foreign import ccall unsafe "dynamic"
  mkErrnoGet :: FunPtr (IO Int32) -> IO Int32

foreign import ccall unsafe "dynamic"
  mkErrnoSet :: FunPtr (Int32 -> IO ()) -> Int32 -> IO ()

foreign import ccall unsafe "dynamic"
  mkErrnoConst :: FunPtr (Int32 -> IO Int32) -> Int32 -> IO Int32

foreign import ccall unsafe "dynamic"
  mkAtomicStore :: FunPtr (Word64 -> Int64 -> Int32 -> IO ()) -> Word64 -> Int64 -> Int32 -> IO ()

foreign import ccall unsafe "dynamic"
  mkAtomicFetchAdd :: FunPtr (Word64 -> Int64 -> Int32 -> IO Int64) -> Word64 -> Int64 -> Int32 -> IO Int64

foreign import ccall unsafe "dynamic"
  mkAtomicLoad :: FunPtr (Word64 -> Int32 -> IO Int64) -> Word64 -> Int32 -> IO Int64

lookupSym :: String -> IO (Ptr ())
lookupSym name = withCString name c_pudu_sys_symbol

testSystemsApiAbiAndGuards :: IO Property
testSystemsApiAbiAndGuards = pure $ ioProperty $ do
  -- 1. Verify bsearch symbol resolution and unknown-symbol rejection.
  pSizeof <- lookupSym "c_sizeof"
  pAlignof <- lookupSym "c_alignof"
  pCkdAdd <- lookupSym "ckd_add_i64"
  pCkdMul <- lookupSym "ckd_mul_i64"
  pMmio32 <- lookupSym "mmio_read_u32"
  pErrnoGet <- lookupSym "errno_get"
  pErrnoSet <- lookupSym "errno_set"
  pErrnoConst <- lookupSym "errno_const"
  pAtStore <- lookupSym "atomic_store_i64"
  pAtAdd <- lookupSym "atomic_fetch_add_i64"
  pAtLoad <- lookupSym "atomic_load_i64"
  pMissing <- lookupSym "nonexistent_pudu_sys_symbol"
  let symsOk =
        all (/= nullPtr)
          [ pSizeof, pAlignof, pCkdAdd, pCkdMul, pMmio32
          , pErrnoGet, pErrnoSet, pErrnoConst, pAtStore, pAtAdd, pAtLoad ]
        && pMissing == nullPtr
  if not symsOk
    then pure False
    else do
      -- 2. Live C ABI oracle: compare host C compiler sizeof/alignof against Storable.
      let cSizeof = mkSizeof (castPtrToFunPtr pSizeof)
          cAlignof = mkAlignof (castPtrToFunPtr pAlignof)
      sizes <- mapM cSizeof [0..11]
      let expectedSizes =
            [ fromIntegral (sizeOf (undefined :: CChar))
            , fromIntegral (sizeOf (undefined :: CShort))
            , fromIntegral (sizeOf (undefined :: CInt))
            , fromIntegral (sizeOf (undefined :: CLong))
            , fromIntegral (sizeOf (undefined :: CLLong))
            , fromIntegral (sizeOf (undefined :: CFloat))
            , fromIntegral (sizeOf (undefined :: CDouble))
            , sizes !! 7 -- long double is target-specific and not in Foreign.C.Types
            , sizes !! 8 -- _Bool
            , fromIntegral (sizeOf (undefined :: Ptr ()))
            , fromIntegral (sizeOf (undefined :: CSize))
            , fromIntegral (sizeOf (undefined :: CPtrdiff))
            ]
      aInt <- cAlignof 2
      aPtr <- cAlignof 9
      let abiOk =
            sizes == expectedSizes
            && aInt == fromIntegral (alignment (undefined :: CInt))
            && aPtr == fromIntegral (alignment (undefined :: Ptr ()))

      -- 3. C23 checked arithmetic overflow boundary cases.
      let ckdAdd = mkCkd (castPtrToFunPtr pCkdAdd)
          ckdMul = mkCkd (castPtrToFunPtr pCkdMul)
      (ovAdd, ovMul, okAdd) <- alloca $ \outPtr -> do
        f1 <- ckdAdd maxBound 1 outPtr
        f2 <- ckdMul minBound (-1) outPtr
        f3 <- ckdAdd 40 2 outPtr
        v3 <- peek outPtr
        pure (f1 == 1, f2 == 1, f3 == 0 && v3 == 42)

      -- 4. MMIO null and unaligned guards set EINVAL cleanly with zero UB.
      let mmio32 = mkMmioRead32 (castPtrToFunPtr pMmio32)
          errnoGet = mkErrnoGet (castPtrToFunPtr pErrnoGet)
          errnoSet = mkErrnoSet (castPtrToFunPtr pErrnoSet)
          errnoConst = mkErrnoConst (castPtrToFunPtr pErrnoConst)
      einval <- errnoConst 14
      errnoSet 0
      rNull <- mmio32 0
      eNull <- errnoGet
      (rUnaligned, eUnaligned) <- allocaBytesAligned 16 16 $ \buf -> do
        errnoSet 0
        let unalignedAddr = fromIntegral (ptrToWordPtr buf) + 1
        r <- mmio32 unalignedAddr
        e <- errnoGet
        pure (r, e)
      let mmioOk = rNull == 0 && eNull == einval && rUnaligned == 0 && eUnaligned == einval

      -- 5. C11 atomics on aligned 64-bit native memory.
      let atStore = mkAtomicStore (castPtrToFunPtr pAtStore)
          atAdd = mkAtomicFetchAdd (castPtrToFunPtr pAtAdd)
          atLoad = mkAtomicLoad (castPtrToFunPtr pAtLoad)
      atomicOk <- allocaBytesAligned 8 8 $ \buf -> do
        let addr = fromIntegral (ptrToWordPtr buf)
        atStore addr 10 4
        prev <- atAdd addr 32 3
        cur <- atLoad addr 1
        pure (prev == 10 && cur == 42)

      pure (abiOk && ovAdd && ovMul && okAdd && mmioOk && atomicOk)
