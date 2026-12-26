{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Test.Eval.VmDifferentialSpec — differential (Tier-1 interpreter vs Tier-2 JIT),
    static bytecode verifier, and escape-buffer bounds properties for `cbits/vm/`. -}
module Pudu.Eval.VmDifferentialSpec
  ( testVmAggregateDifferential
  , testVmBytecodeVerifier
  , testVmCallDifferential
  , testVmEscapeBounds
  , testVmFloatDifferential
  , testVmIntDifferential
  ) where

import Data.Bits (shiftL, (.|.))
import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Unsafe as ByteString
import Data.Int (Int32, Int64)
import Data.Word (Word16, Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca, allocaBytes)
import Foreign.Marshal.Array (peekArray, pokeArray, withArray)
import Foreign.Ptr (Ptr, castPtr, nullPtr, plusPtr)
import Foreign.Storable (peek, peekElemOff, poke, pokeElemOff)
import GHC.Float (castDoubleToWord64)
import Test.QuickCheck
  ( Gen
  , Property
  , choose
  , counterexample
  , elements
  , forAll
  , ioProperty
  , vectorOf
  , (.&&.)
  , (===)
  )

foreign import ccall unsafe "pudu_vm_verify_chunk"
  c_verify :: Ptr Word64 -> Word32 -> Word32 -> Word32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec"
  c_exec_jit :: Ptr Word64 -> Ptr Int64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_interp"
  c_exec_interp :: Ptr Word64 -> Ptr Int64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_tagged"
  c_tagged_jit :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_tagged_interp"
  c_tagged_interp :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_call"
  c_call_jit :: Ptr Word64 -> Ptr Int64 -> Word32 -> Word32 -> Word32 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_call_interp"
  c_call_interp :: Ptr Word64 -> Ptr Int64 -> Word32 -> Word32 -> Word32 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_html_escape"
  c_html_escape :: Ptr Word8 -> Int64 -> Ptr Word8 -> Int64 -> IO Int64

foreign import ccall unsafe "pudu_vm_json_escape"
  c_json_escape :: Ptr Word8 -> Int64 -> Ptr Word8 -> Int64 -> IO Int64

enc :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
enc op dst s1 s2 =
  fromIntegral op
    .|. (fromIntegral dst `shiftL` 8)
    .|. (fromIntegral s1 `shiftL` 24)
    .|. (fromIntegral s2 `shiftL` 40)

genEdgeInt :: Gen Int64
genEdgeInt = elements
  [ 0, 1, -1, 2, -2, 7, 42, -99, 1024
  , maxBound, minBound, maxBound - 1, minBound + 1
  ]

genIntProgram :: Gen ([Word64], [Int64])
genIntProgram = do
  let regCount = 8
  initRegs <- vectorOf regCount genEdgeInt
  nInsns <- choose (4 :: Int, 20)
  body <- vectorOf nInsns $ do
    op <- elements [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 20, 21, 22, 23, 24, 25 :: Word8]
    dst <- fromIntegral <$> choose (0 :: Int, regCount - 1)
    s1  <- fromIntegral <$> choose (0 :: Int, regCount - 1)
    s2  <- fromIntegral <$> choose (0 :: Int, regCount - 1)
    pure (enc op dst s1 s2)
  pure (body <> [enc 0 0 0 0], initRegs)

testVmIntDifferential :: IO Property
testVmIntDifferential = pure $ forAll genIntProgram $ \(code, initRegs) -> ioProperty $ do
  let n = length initRegs
  vstat <- withArray code $ \cp -> c_verify cp (fromIntegral (length code)) (fromIntegral n) 25
  (fJit, pcJit, rJit) <- runInt c_exec_jit code initRegs
  (fInt, pcInt, rInt) <- runInt c_exec_interp code initRegs
  pure $ counterexample ("verify=" <> show vstat <> " jit=" <> show (fJit, pcJit) <> " interp=" <> show (fInt, pcInt)) $
    (vstat === 0)
      .&&. (fJit === fInt)
      .&&. (if fJit == 0 then rJit === rInt else pcJit === pcInt)
 where
  runInt fn code regs =
    withArray code $ \cp ->
      withArray regs $ \rp ->
        alloca $ \fp -> do
          poke fp (-1)
          f <- fn cp rp 10000 nullPtr fp
          pc <- peek fp
          out <- peekArray (length regs) rp
          pure (f, pc, out)

genEdgeFloat :: Gen Double
genEdgeFloat = elements
  [ 0.0, -0.0, 1.0, -1.0, 0.5, -2.25, 1e12, -1e-9, 1.0 / 0.0, -1.0 / 0.0, 0.0 / 0.0 ]

genFloatProgram :: Gen ([Word64], [Double])
genFloatProgram = do
  initFloats <- vectorOf 6 genEdgeFloat
  nInsns <- choose (3 :: Int, 12)
  body <- vectorOf nInsns $ do
    op <- elements [26, 27, 28, 29, 30, 31, 32, 33, 45, 46 :: Word8]
    s1 <- fromIntegral <$> choose (0 :: Int, 5)
    s2 <- fromIntegral <$> choose (0 :: Int, 5)
    dst <- if op >= 31 && op <= 33 then fromIntegral <$> choose (6 :: Int, 7) else fromIntegral <$> choose (0 :: Int, 5)
    pure (enc op dst s1 s2)
  pure (body <> [enc 0 0 0 0], initFloats)

testVmFloatDifferential :: IO Property
testVmFloatDifferential = pure $ forAll genFloatProgram $ \(code, floats) -> ioProperty $ do
  vstat <- withArray code $ \cp -> c_verify cp (fromIntegral (length code)) 8 46
  (fJit, outJit) <- runTagged c_tagged_jit code floats
  (fInt, outInt) <- runTagged c_tagged_interp code floats
  pure $ counterexample ("verify=" <> show vstat) $
    (vstat, fJit, outJit) === (0, fInt, outInt)
 where
  runTagged fn code fs =
    withArray code $ \cp ->
      allocaBytes (8 * 16) $ \vp ->
        allocaBytes 64 $ \ap ->
          alloca $ \fp -> do
            mapM_ (\(i, d) -> do
              let s = vp `plusPtr` (i * 16)
              poke (castPtr s :: Ptr Word32) 3
              poke (castPtr (s `plusPtr` 4) :: Ptr Word32) 0
              poke (castPtr (s `plusPtr` 8) :: Ptr Double) d) (zip [0 ..] fs)
            mapM_ (\i -> do
              let s = vp `plusPtr` (i * 16)
              poke (castPtr s :: Ptr Word32) 1
              poke (castPtr (s `plusPtr` 4) :: Ptr Word32) 0
              poke (castPtr (s `plusPtr` 8) :: Ptr Int64) 0) [6, 7]
            f <- fn cp vp 8 ap 64 10000 nullPtr fp
            fbits <- mapM (\i -> castDoubleToWord64 <$> peek (castPtr (vp `plusPtr` (i * 16 + 8)) :: Ptr Double)) [0 .. 5]
            bbits <- mapM (\i -> peek (castPtr (vp `plusPtr` (i * 16 + 8)) :: Ptr Int64)) [6, 7]
            pure (f, (fbits, map fromIntegral bbits :: [Word64]))

{-| Differential check on recursive `fib(n)` bytecode (`n` in `0..45`):
    Tier-2 ARM64 memo JIT vs Tier-1 C11 computed-goto interpreter. -}
testVmCallDifferential :: IO Property
testVmCallDifferential = pure $ forAll (choose (0 :: Int64, 45)) $ \n -> ioProperty $ do
  -- fib(r0): if r0 <= 1 { r0 } else { fib(r0 - 1) + fib(r0 - 2) }
  -- stride = 8
  let code =
        [ enc 1 1 0 0, 1                 -- 0..1: r1 = 1
        , enc 10 2 0 1                   -- 2:    r2 = (r0 <= 1)
        , enc 16 0 2 6                   -- 3:    jz r2 -> 6
        , enc 2 7 0 0                    -- 4:    r7 = r0
        , enc 18 0 0 15                  -- 5:    jmp -> 15
        , enc 4 8 0 1                    -- 6:    r8 (callee r0) = r0 - 1
        , enc 34 3 8 0                   -- 7:    r3 = call(stride=8, pc=0)
        , enc 1 4 0 0, 2                 -- 8..9: r4 = 2
        , enc 4 8 0 4                    -- 10:   r8 (callee r0) = r0 - 2
        , enc 34 5 8 0                   -- 11:   r5 = call(stride=8, pc=0)
        , enc 3 6 3 5                    -- 12:   r6 = r3 + r5
        , enc 2 7 6 0                    -- 13:   r7 = r6
        , enc 18 0 0 15                  -- 14:   jmp -> 15
        , enc 36 0 7 0                   -- 15:   ret r7
        ]
      stride = 8
      maxD = 100
      cap = stride * (maxD + 2)
  (fJit, rJit) <- runCall c_call_jit code n cap maxD
  (fInt, rInt) <- runCall c_call_interp code n cap maxD
  pure ((fJit, rJit) === (fInt, rInt))
 where
  runCall fn code n cap maxD =
    withArray code $ \cp ->
      allocaBytes (cap * 8) $ \rp ->
        alloca $ \fp -> do
          pokeArray (castPtr rp :: Ptr Int64) (n : replicate (cap - 1) 0)
          f <- fn cp (castPtr rp) (fromIntegral cap) (fromIntegral maxD) 1 (-1) nullPtr fp
          rv <- peek (castPtr rp :: Ptr Int64)
          pure (f, rv)

testVmBytecodeVerifier :: IO Property
testVmBytecodeVerifier = pure $ ioProperty $ do
  c1 <- withArray [enc 0 0 0 0] $ \cp -> c_verify cp 0 8 43             -- empty -> 1
  c2 <- withArray [enc 99 0 0 0, enc 0 0 0 0] $ \cp -> c_verify cp 2 8 43 -- bad op -> 2
  c3 <- withArray [enc 1 0 0 0] $ \cp -> c_verify cp 1 8 43             -- truncated LOAD_IMM -> 3
  c4 <- withArray [enc 2 8 0 0, enc 0 0 0 0] $ \cp -> c_verify cp 2 8 43  -- dst >= reg_cap -> 4
  c5 <- withArray [enc 18 0 0 5, enc 0 0 0 0] $ \cp -> c_verify cp 2 8 43 -- target OOB -> 5
  c6 <- withArray [enc 1 0 0 0, 42, enc 18 0 0 1, enc 0 0 0 0] $ \cp -> c_verify cp 4 8 43 -- jump into imm -> 5
  c7 <- withArray [enc 2 0 1 0] $ \cp -> c_verify cp 1 8 44             -- no terminator -> 6
  c8 <- withArray [enc 1 0 0 0, 42, enc 44 0 1 2, enc 0 0 0 0] $ \cp -> c_verify cp 4 8 44 -- valid -> 0
  pure ((c1, c2, c3, c4, c5, c6, c7, c8) === (1, 2, 3, 4, 5, 5, 6, 0))

testVmAggregateDifferential :: IO Property
testVmAggregateDifferential = pure $ forAll genAggCase $ \(arrElems, recInt, recFlt, idx, fIdx, sA, sB) -> ioProperty $ do
  let code =
        [ enc 43 7 8 9  -- r7 = (sA == sB)
        , enc 42 10 8 0 -- r10 = sA.length (UTF-8 bytes)
        , enc 41 2 0 0  -- r2 = arr.length()
        , enc 40 3 0 5  -- r3 = arr[r5] (Int or OOB)
        , enc 38 4 1 (fromIntegral fIdx) -- r4 = rec.field[fIdx] (Int/Float or OOB)
        , enc 3 6 2 3   -- r6 = len + arr[idx]
        , enc 44 0 5 6  -- arr[idx] = r6 (OP_ARRAY_SET)
        , enc 40 3 0 5  -- r3 = arr[idx] (read back mutated slot)
        , enc 48 11 1 6 -- r11 = Variant(tag=1, payload=r6)
        , enc 49 12 11 0 -- r12 = tag(r11)
        , enc 50 13 11 0 -- r13 = payload(r11)
        , enc 3 6 12 13 -- r6 = tag + payload
        , enc 0 0 0 0
        ]
  (fJit, pcJit, rJit) <- runAgg c_tagged_jit code arrElems recInt recFlt idx sA sB
  (fInt, pcInt, rInt) <- runAgg c_tagged_interp code arrElems recInt recFlt idx sA sB
  pure $ counterexample ("jit=" <> show (fJit, pcJit, rJit) <> " interp=" <> show (fInt, pcInt, rInt)) $
    (fJit === fInt)
      .&&. (if fJit == 0 then rJit === rInt else pcJit === pcInt)
 where
  genAggCase = do
    n <- choose (1 :: Int, 6)
    xs <- vectorOf n (choose (-1000 :: Int64, 1000))
    ri <- choose (-500 :: Int64, 500)
    rf <- elements [0.0, 1.5, -2.25, 1e12, -0.0 :: Double]
    idx <- choose (-1 :: Int64, fromIntegral n + 1)
    fIdx <- choose (0 :: Int, 2)
    let strs =
          [ "", "a", "pudu-vm", "pudu-vM", "pudu-vm!"
          , "pudu-vm-swar-long-string-01234567"
          , "pudu-vm-swar-long-string-01234568"
          ]
    sA <- elements strs
    sB <- elements strs
    pure (xs, ri, rf, idx, fIdx, sA, sB)
  pokeIntVal ptr i v = do
    let s = ptr `plusPtr` (i * 16)
    poke (castPtr s :: Ptr Word32) (2 :: Word32)
    poke (castPtr (s `plusPtr` 4) :: Ptr Word32) (0 :: Word32)
    poke (castPtr (s `plusPtr` 8) :: Ptr Int64) v
  pokeFltVal ptr i d = do
    let s = ptr `plusPtr` (i * 16)
    poke (castPtr s :: Ptr Word32) (3 :: Word32)
    poke (castPtr (s `plusPtr` 4) :: Ptr Word32) (0 :: Word32)
    poke (castPtr (s `plusPtr` 8) :: Ptr Double) d
  pokeStrVal ptr i cptr len = do
    let s = ptr `plusPtr` (i * 16)
    poke (castPtr s :: Ptr Word32) (4 :: Word32)
    poke (castPtr (s `plusPtr` 4) :: Ptr Word32) (fromIntegral len :: Word32)
    poke (castPtr (s `plusPtr` 8) :: Ptr (Ptr Word8)) (castPtr cptr)
  runAgg fn code xs ri rf idx sA sB =
    withArray code $ \cp ->
      allocaBytes (14 * 16) $ \vp ->
        allocaBytes (max 1 (length xs) * 16) $ \ap ->
          allocaBytes (2 * 16) $ \rp ->
            allocaBytes 64 $ \arena ->
              alloca $ \fp ->
                ByteString.unsafeUseAsCStringLen (ByteString.pack (map (fromIntegral . fromEnum) sA)) $ \(pA, lA) ->
                  ByteString.unsafeUseAsCStringLen (ByteString.pack (map (fromIntegral . fromEnum) sB)) $ \(pB, lB) -> do
                    mapM_ (\(i, v) -> pokeIntVal ap i v) (zip [0 ..] xs)
                    pokeIntVal rp 0 ri
                    pokeFltVal rp 1 rf
                    -- r0 = Array
                    poke (castPtr vp :: Ptr Word32) (6 :: Word32)
                    poke (castPtr (vp `plusPtr` 4) :: Ptr Word32) (fromIntegral (length xs) :: Word32)
                    poke (castPtr (vp `plusPtr` 8) :: Ptr (Ptr Word8)) ap
                    -- r1 = Record{ri, rf}
                    let r1 = vp `plusPtr` 16
                    poke (castPtr r1 :: Ptr Word32) (7 :: Word32)
                    poke (castPtr (r1 `plusPtr` 4) :: Ptr Word32) (2 :: Word32)
                    poke (castPtr (r1 `plusPtr` 8) :: Ptr (Ptr Word8)) rp
                    -- r5 = idx, r8 = sA, r9 = sB
                    pokeIntVal vp 5 idx
                    pokeStrVal vp 8 pA lA
                    pokeStrVal vp 9 pB lB
                    f <- fn cp vp 14 arena 64 (-1) nullPtr fp
                    fpc <- peek fp
                    r2 <- peek (castPtr (vp `plusPtr` (2 * 16 + 8)) :: Ptr Int64)
                    r3 <- peek (castPtr (vp `plusPtr` (3 * 16 + 8)) :: Ptr Int64)
                    r4 <- peek (castPtr (vp `plusPtr` (4 * 16 + 8)) :: Ptr Word64)
                    r6 <- peek (castPtr (vp `plusPtr` (6 * 16 + 8)) :: Ptr Int64)
                    r7 <- peek (castPtr (vp `plusPtr` (7 * 16 + 8)) :: Ptr Int64)
                    r10 <- peek (castPtr (vp `plusPtr` (10 * 16 + 8)) :: Ptr Int64)
                    pure (f, fpc, (r2, r3, r4, r6, r7, r10))

testVmEscapeBounds :: IO Property
testVmEscapeBounds = pure $ ioProperty $ do
  let htmlIn = ByteString.pack (map (fromIntegral . fromEnum) "<script>&\"'")
      jsonIn = ByteString.pack (map (fromIntegral . fromEnum) "\x01\"\\\n")
  okHtml <- checkTight c_html_escape htmlIn 12
  okJson <- checkTight c_json_escape jsonIn 6
  pure ((okHtml, okJson) === (True, True))
 where
  canary = 0xA5 :: Word8
  checkTight fn inp cap =
    ByteString.unsafeUseAsCStringLen inp $ \(sp, slen) ->
      allocaBytes (cap + 8) $ \dp -> do
        mapM_ (\i -> pokeElemOff dp i canary) [0 .. cap + 7]
        res <- fn (castPtr sp) (fromIntegral slen) dp (fromIntegral cap)
        after <- mapM (peekElemOff dp) [cap .. cap + 7]
        pure (res == (-2) && all (== canary) after)
