{-| @Backend.Emit.Foreign.Settled — the systems shim's constants a generated
    unit calls directly, so the target's own C headers settle them while it
    compiles instead of the loader finding them as it runs. -}
module Pudu.Backend.Emit.Foreign.Settled (settledConstant) where

import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Core (CoreForeign (..))

{-| Every function `sys/pudu_sys_constants.h` defines, by shim symbol. -}
settledSymbols :: Set Text
settledSymbols = Set.fromList
  [ "c_alignof"
  , "c_clocks_per_sec"
  , "c_limit"
  , "c_seek_const"
  , "c_sizeof"
  , "errno_const"
  , "is_little_endian"
  , "platform_arch"
  , "platform_os"
  , "posix_available"
  , "posix_const"
  ]

{-| The C function answering a declaration whose value the target settles. -}
settledConstant :: CoreForeign -> Maybe Text
settledConstant declared
  | coreForeignLibrary declared == "pudu_sys", Set.member symbol settledSymbols = Just ("pudu_sys_" <> symbol)
  | otherwise = Nothing
 where
  symbol = coreForeignSymbol declared
