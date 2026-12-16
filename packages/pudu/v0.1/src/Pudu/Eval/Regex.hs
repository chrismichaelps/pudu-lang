{-| @Pudu.Eval.Regex — RE2-inspired linear-time Thompson NFA and PikeVM
    interpreter builtins (`regexIsMatch`, `regexFindSlots`) matching
    [[Backend Runtime Kernel Regex]]. -}
module Pudu.Eval.Regex
  ( callRegexIsMatch
  , callRegexFindSlots
  , callRegexFindAllSlots
  ) where

import Data.Char (ord)
import Data.Foldable (toList)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.IntSet as IntSet
import qualified Data.Sequence as Seq
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Eval.Env (Evaluator, abortAt)
import Pudu.Eval.Value (Value (..), intOf)
import Pudu.Source (Span)

callRegexIsMatch :: Span -> [Value] -> Evaluator Value
callRegexIsMatch spanValue arguments = case arguments of
  [ArrayValue codeSeq, ArrayValue clsSeq, StrValue _prefix, BoolValue anchored, StrValue subject] -> do
    (codeLen, code) <- expectInts spanValue "regexIsMatch" codeSeq
    (clsLen, cls) <- expectInts spanValue "regexIsMatch" clsSeq
    pure (BoolValue (runIsMatch codeLen code clsLen cls anchored subject))
  _ -> abortAt (Just spanValue) "E7012" "wrong arguments for regexIsMatch" Nothing

callRegexFindSlots :: Span -> [Value] -> Evaluator Value
callRegexFindSlots spanValue arguments = case arguments of
  [ArrayValue codeSeq, ArrayValue clsSeq, IntValue _ groups, StrValue _prefix, BoolValue anchored, StrValue subject, IntValue _ startChar] -> do
    (codeLen, code) <- expectInts spanValue "regexFindSlots" codeSeq
    (clsLen, cls) <- expectInts spanValue "regexFindSlots" clsSeq
    let result = runFindSlots codeLen code clsLen cls (fromIntegral groups) anchored subject (fromIntegral startChar)
    pure (ArrayValue (Seq.fromList (map (intOf . toInteger) result)))
  _ -> abortAt (Just spanValue) "E7012" "wrong arguments for regexFindSlots" Nothing

callRegexFindAllSlots :: Span -> [Value] -> Evaluator Value
callRegexFindAllSlots spanValue arguments = case arguments of
  [ArrayValue codeSeq, ArrayValue clsSeq, IntValue _ groups, StrValue _prefix, BoolValue anchored, StrValue subject] -> do
    (codeLen, code) <- expectInts spanValue "regexFindAllSlots" codeSeq
    (clsLen, cls) <- expectInts spanValue "regexFindAllSlots" clsSeq
    let result = runFindAllSlots codeLen code clsLen cls (fromIntegral groups) anchored subject
    pure (ArrayValue (Seq.fromList (map (intOf . toInteger) result)))
  _ -> abortAt (Just spanValue) "E7012" "wrong arguments for regexFindAllSlots" Nothing

expectInts :: Span -> Text -> Seq.Seq Value -> Evaluator (Int, IntMap Int)
expectInts spanValue name values = do
  ints <- traverse unwrap (toList values)
  pure (length ints, IntMap.fromList (zip [0 ..] ints))
 where
  unwrap (IntValue _ n) = pure (fromIntegral n)
  unwrap _ = abortAt (Just spanValue) "E7012" ("wrong element type for " <> name) Nothing

atInt :: IntMap Int -> Int -> Int
atInt m i = IntMap.findWithDefault 0 i m

foldAscii :: Int -> Int
foldAscii cp = if cp >= 65 && cp <= 90 then cp + 32 else cp

isWordChar :: Int -> Bool
isWordChar cp =
  (cp >= 48 && cp <= 57) || (cp >= 65 && cp <= 90) || (cp >= 97 && cp <= 122) || cp == 95

anchorOk :: Int -> Int -> IntMap Int -> Int -> Bool
anchorOk kind len cps pos = case kind of
  0 -> pos == 0
  6 -> pos == 0
  1 -> pos == len
  7 -> pos == len
  2 -> beforeWord /= afterWord
  3 -> beforeWord == afterWord
  4 -> pos == 0 || atInt cps (pos - 1) == 10
  5 -> pos == len || atInt cps pos == 10
  _ -> False
 where
  beforeWord = pos > 0 && isWordChar (atInt cps (pos - 1))
  afterWord = pos < len && isWordChar (atInt cps pos)

classMatch :: Int -> IntMap Int -> Int -> Int -> Int -> Bool
classMatch clsLen cls off ci cp
  | off < 0 || off + 2 > clsLen = False
  | off + 2 + nr * 2 > clsLen = False
  | otherwise = if negated then not inside else inside
 where
  negated = atInt cls off /= 0
  nr = atInt cls (off + 1)
  c = if ci /= 0 then foldAscii cp else cp
  up = if c >= 97 && c <= 122 then c - 32 else c
  inside = go 0
  go i
    | i >= nr = False
    | otherwise =
        let lo = atInt cls (off + 2 + i * 2)
            hi = atInt cls (off + 2 + i * 2 + 1)
            ok = if ci /= 0
              then (c >= lo && c <= hi) || (cp >= lo && cp <= hi) || (up >= lo && up <= hi)
              else c >= lo && c <= hi
         in ok || go (i + 1)

stepMatch :: IntMap Int -> Int -> IntMap Int -> Int -> Int -> Bool
stepMatch code clsLen cls pc cp = case atInt code (pc * 3) of
  0 -> let a1 = atInt code (pc * 3 + 1); a2 = atInt code (pc * 3 + 2)
        in if a2 /= 0 then foldAscii cp == foldAscii a1 else cp == a1
  1 -> let a1 = atInt code (pc * 3 + 1) in a1 /= 0 || cp /= 10
  2 -> classMatch clsLen cls (atInt code (pc * 3 + 1)) (atInt code (pc * 3 + 2)) cp
  _ -> False

runIsMatch :: Int -> IntMap Int -> Int -> IntMap Int -> Bool -> Text -> Bool
runIsMatch codeLen code clsLen cls anchored subject
  | ninst == 0 = False
  | otherwise = go 0 []
 where
  ninst = codeLen `div` 3
  charList = map ord (Text.unpack subject)
  clen = length charList
  cps = IntMap.fromList (zip [0 ..] charList)
  go pos seeds
    | pos > clen = False
    | otherwise =
        let starts = seeds <> [0 | not anchored || pos == 0]
            (hit, active) = closeNfa IntSet.empty starts []
         in if hit
              then True
              else if pos == clen || (null active && anchored)
                then False
                else
                  let cp = atInt cps pos
                      nextSeeds = [pc + 1 | pc <- active, stepMatch code clsLen cls pc cp]
                   in go (pos + 1) nextSeeds
   where
    closeNfa _ [] acc = (False, reverse acc)
    closeNfa seen (pc : rest) acc
      | pc < 0 || pc >= ninst || IntSet.member pc seen = closeNfa seen rest acc
      | otherwise =
          let seen' = IntSet.insert pc seen
              op = atInt code (pc * 3)
           in case op of
                7 -> (True, [])
                4 -> closeNfa seen' (atInt code (pc * 3 + 1) : rest) acc
                3 -> closeNfa seen' (atInt code (pc * 3 + 1) : atInt code (pc * 3 + 2) : rest) acc
                5 -> closeNfa seen' (pc + 1 : rest) acc
                6 ->
                  if anchorOk (atInt code (pc * 3 + 1)) clen cps pos
                    then closeNfa seen' (pc + 1 : rest) acc
                    else closeNfa seen' rest acc
                _ -> closeNfa seen' rest (pc : acc)

{-| A subject's length in characters and its code points by index, built
    once for every search over it. -}
data Subject = Subject !Int !(IntMap Int)

subjectOf :: Text -> Subject
subjectOf subject = Subject (length charList) (IntMap.fromList (zip [0 ..] charList))
 where
  charList = map ord (Text.unpack subject)

runFindSlots :: Int -> IntMap Int -> Int -> IntMap Int -> Int -> Bool -> Text -> Int -> [Int]
runFindSlots codeLen code clsLen cls groups anchored subject =
  searchFrom codeLen code clsLen cls groups anchored (subjectOf subject)

{-| Every non-overlapping match, slots end to end; an empty match moves the
    next search one character on. -}
runFindAllSlots :: Int -> IntMap Int -> Int -> IntMap Int -> Int -> Bool -> Text -> [Int]
runFindAllSlots codeLen code clsLen cls groups anchored subject = collect 0
 where
  prepared@(Subject clen _) = subjectOf subject
  collect from
    | from > clen = []
    | otherwise = case searchFrom codeLen code clsLen cls groups anchored prepared from of
        found@(first : end : _) -> found <> collect (if end > first then end else first + 1)
        _ -> []

searchFrom :: Int -> IntMap Int -> Int -> IntMap Int -> Int -> Bool -> Subject -> Int -> [Int]
searchFrom codeLen code clsLen cls groups anchored (Subject clen cps) startChar
  | ninst == 0 || groups < 0 || startPos > clen = []
  | otherwise = case go startPos [] Nothing of
      Nothing -> []
      Just best -> [IntMap.findWithDefault (-1) s best | s <- [0 .. nslots - 1]]
 where
  ninst = codeLen `div` 3
  nslots = (groups + 1) * 2
  startPos = max 0 startChar
  go pos cur best
    | pos > clen = best
    | otherwise =
        let (seen1, nxt1, best1) = foldThreads pos IntSet.empty [] best cur
            (nxt2, best2) = case best1 of
              Just _ -> (nxt1, best1)
              Nothing
                | not anchored || pos == 0 ->
                    let (_, n2, b2) = addThread pos seen1 nxt1 Nothing (0, IntMap.empty)
                     in (n2, b2)
                | otherwise -> (nxt1, best1)
            active = reverse nxt2
         in case best2 of
              Just _ | null active -> best2
              _ | pos == clen -> best2
              Nothing | null active && anchored -> Nothing
              _ ->
                let cp = atInt cps pos
                    stepped = [(pc + 1, sl) | (pc, sl) <- active, stepMatch code clsLen cls pc cp]
                 in go (pos + 1) stepped best2
  foldThreads _ seen acc best [] = (seen, acc, best)
  foldThreads pos seen acc best (th : rest) =
    let (seen', acc', hit) = addThread pos seen acc Nothing th
     in case hit of
          Just found -> (seen', acc', Just found)
          Nothing -> foldThreads pos seen' acc' best rest
  addThread pos seen0 acc0 _ (startPc, startSlots) = walk seen0 acc0 [(startPc, startSlots)]
   where
    walk seen acc [] = (seen, acc, Nothing)
    walk seen acc ((pc, sl) : rest)
      | pc < 0 || pc >= ninst || IntSet.member pc seen = walk seen acc rest
      | otherwise =
          let seen' = IntSet.insert pc seen
              op = atInt code (pc * 3)
           in case op of
                7 -> (seen', acc, Just sl)
                4 -> walk seen' acc ((atInt code (pc * 3 + 1), sl) : rest)
                3 ->
                  let t1 = atInt code (pc * 3 + 1)
                      t2 = atInt code (pc * 3 + 2)
                   in walk seen' acc ((t1, sl) : (t2, sl) : rest)
                5 ->
                  let slot = atInt code (pc * 3 + 1)
                      sl' = if slot >= 0 && slot < nslots then IntMap.insert slot pos sl else sl
                   in walk seen' acc ((pc + 1, sl') : rest)
                6 ->
                  if anchorOk (atInt code (pc * 3 + 1)) clen cps pos
                    then walk seen' acc ((pc + 1, sl) : rest)
                    else walk seen' acc rest
                _ -> walk seen' ((pc, sl) : acc) rest
