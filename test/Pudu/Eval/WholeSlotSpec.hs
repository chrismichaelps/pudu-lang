{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Test.Eval.WholeSlotSpec — a loop that only moves a value with a length or
    a tag moves all of it, whether the value is a name's, an element or a
    field. -}
module Pudu.Eval.WholeSlotSpec (wholeSlotProperties) where

import Data.Bits (shiftL, (.|.))
import Data.Int (Int32, Int64)
import Data.Text (Text)
import Data.Word (Word16, Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca, allocaBytes)
import Foreign.Marshal.Array (allocaArray, peekArray, pokeArray, withArrayLen)
import Foreign.Ptr (Ptr, castPtr, minusPtr, nullPtr, plusPtr)
import Test.QuickCheck (Gen, Property, choose, conjoin, counterexample, forAll, ioProperty, listOf1, oneof, (.&&.), (===))

import Pudu.Eval.VmCoverageSpec (agrees)

wholeSlotProperties :: [(String, IO Property)]
wholeSlotProperties =
  [ ("whole slots: names, elements and fields moved in a loop match the evaluator", conjoin <$> mapM agrees moves)
  , ("whole slots: elements of a dynamic type keep their own kinds", conjoin <$> mapM agrees mixed)
  , ("whole slots: generated code moves the header with the payload", pure movesHeaders)
  ]

moves :: [([Text], [Text], Text)]
moves =
  [ ([], ["var a = [\"a\", \"bbbb\", \"cc\"]"] <> turns "let t = a[0]\n a[0] = a[1]\n a[1] = a[2]\n a[2] = t", "a")
  , ([], ["var a = [\"a\", \"bbbb\", \"cc\"]", "let word = \"longer\""] <> turns "a[i % 3] = word", "a")
  , ([], ["var a = \"x\"", "var b = \"longer\""] <> turns "let t = a\n a = b\n b = t", "(a, b)")
  , ([], ["var slots = [Some(1), None, Some(3)]", "let empty: Option[Int] = None"] <> turns "slots[i % 3] = empty", "slots")
  , ([], ["var slots = [Some(1), None, Some(3)]", "var last: Option[Int] = None"] <> turns "last = slots[i % 2]", "last")
  , (held, ["var held = Held{last: Some(4), size: 0}", "let empty: Option[Int] = None"] <> turns "held.last = empty", "held")
  , (held, ["let held = Held{last: Some(4), size: 0}", "var out: Option[Int] = None"] <> turns "out = held.last", "out")
  , (light, ["var lights = [Red, Green, Blue]"] <> turns "let t = lights[0]\n lights[0] = lights[i % 3]\n lights[i % 3] = t", "lights")
  , ([], ["var a = [1, 2, 3]"] <> turns "let t = a[0]\n a[0] = a[i % 3]\n a[i % 3] = t", "a")
  , ([], ["var a = [1.5, 2.5, 0.5]"] <> turns "let t = a[0]\n a[0] = a[i % 3]\n a[i % 3] = t", "a")
  ]
 where
  turns body = ["for i in 0..5 { " <> body <> " }"]
  held = ["type Held = { mut last: Option[Int], mut size: Int }"]
  light = ["type Light = Red | Green | Blue"]

mixed :: [([Text], [Text], Text)]
mixed =
  [ (named, ["let xs: Array[dynamic Named] = [2.5, true, A{x: 1}]", "var last: Array[dynamic Named] = [1.5]", "for i in 0..3 { last = xs }"], "last")
  , (named, ["let xs: Array[dynamic Named] = [2.5, 0.5, true]", "var last: Array[dynamic Named] = [1.5]", "for x in xs { last = last.push(x) }"], "last")
  ]
 where
  named =
    [ "trait Named { fn label(self: &Self) -> Str }"
    , "type A = { x: Int }"
    , "impl Named for A { fn label(self: &Self) -> Str { \"a\" } }"
    , "impl Named for Float { fn label(self: &Self) -> Str { \"float\" } }"
    , "impl Named for Bool { fn label(self: &Self) -> Str { \"bool\" } }"
    ]

foreign import ccall unsafe "pudu_vm_exec_tagged"
  runGenerated :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec_tagged_interp"
  runInterpreted :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

{-| Registers 0 to 7 hold values with a length, 8 an array of four, 9 a record
    of four, and 10 to 13 the indices 0 to 3. -}
movesHeaders :: Property
movesHeaders = forAll (listOf1 instruction) $ \body -> ioProperty $ do
  let code = body <> [0]
  generated <- slotsAfter runGenerated code
  interpreted <- slotsAfter runInterpreted code
  pure (counterexample (show body) (fst generated === 0 .&&. generated === interpreted))
 where
  instruction :: Gen Word64
  instruction = oneof
    [ insn 2 <$> name <*> name <*> pure 0
    , insn 40 <$> name <*> pure 8 <*> index
    , insn 44 8 <$> index <*> name
    , insn 38 <$> name <*> pure 9 <*> choose (0, 3)
    , insn 39 9 <$> choose (0, 3) <*> name
    ]
  name = choose (0, 7)
  index = choose (10, 13)

insn :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
insn op dst s1 s2 =
  fromIntegral op .|. (fromIntegral dst `shiftL` 8) .|. (fromIntegral s1 `shiftL` 24) .|. (fromIntegral s2 `shiftL` 40)

-- | The fault, and every slot a move can reach, as header and payload words.
slotsAfter
  :: (Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32)
  -> [Word64] -> IO (Int32, [Word64])
slotsAfter run code =
  withArrayLen code $ \_ program ->
    allocaArray (2 * registers) $ \slots ->
      allocaArray (2 * 8) $ \items ->
        allocaBytes 64 $ \arena ->
          alloca $ \place -> do
            pokeArray items (concat [text (100 + i) | i <- [0 .. 7]])
            pokeArray slots (concat [text i | i <- [0 .. 7]]
              <> [header 6 4, address items, header 7 4, address (items `plusPtr` 64)]
              <> concat [[header 2 0, i] | i <- [0 .. 3]])
            fault <- run program (castPtr slots) (fromIntegral registers) arena 64 (-1) nullPtr place
            names <- peekArray (2 * 8) slots
            held <- peekArray (2 * 8) items
            pure (fault, names <> held)
 where
  registers = 14 :: Int
  -- A text of its own length; the payload is never read, only moved.
  text i = [header 4 (i + 1), 4096 + i]
  header kind len = kind .|. (len `shiftL` 32) :: Word64
  address :: Ptr Word64 -> Word64
  address pointer = fromIntegral (pointer `minusPtr` nullPtr)
