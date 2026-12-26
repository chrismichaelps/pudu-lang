{-| @Backend.Runtime.Kernel.Checksum — CRC-32, CRC-32C, CRC-64 and FNV-1a, chained from a
    previous result. -}
module Pudu.Backend.Runtime.Kernel.Checksum (checksumKernelParts) where

import Data.Bits (shiftR, testBit, xor)
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Word (Word64)

{-| Each part: its name, the parts it needs, and its lines. -}
checksumKernelParts :: [(Text, [Text], [Text])]
checksumKernelParts =
  [ ("checksum_known", [],
      [ "static int pudu_checksum_known(pudu_int code) {"
      , "  return !code.negative && code.bits <= 4;"
      , "}"
      ])
  , ("checksum", ["make"],
      [ "/* Table-driven CRC-32 IEEE (0), CRC-32C (1), CRC-64 ECMA (2), FNV-1a 32 (3),"
      , "   or FNV-1a 64 (4). A CRC's previous value is its finished result, inverted"
      , "   back into the register. */"
      ] <> crcTable "uint32_t" "pudu_crc32_ieee_tbl" "UINT32_C" 0xedb88320
        <> crcTable "uint32_t" "pudu_crc32_cast_tbl" "UINT32_C" 0x82f63b78
        <> crcTable "uint64_t" "pudu_crc64_ecma_tbl" "UINT64_C" 0xc96c5795d7870f42 <>
      [ "static pudu_int pudu_checksum(pudu_int code, pudu_int previous, pudu_box *message) {"
      , "  pudu_text bytes = message->fields[0].text;"
      , "  uint64_t state = previous.bits;"
      , "  if (code.bits <= 1) {"
      , "    const uint32_t *tbl = code.bits == 0 ? pudu_crc32_ieee_tbl : pudu_crc32_cast_tbl;"
      , "    uint32_t held = ~(uint32_t)state;"
      , "    for (size_t i = 0; i < bytes.length; ++i) held = tbl[(held ^ bytes.bytes[i]) & 0xffU] ^ (held >> 8);"
      , "    return pudu_make((uint32_t)~held, 0);"
      , "  }"
      , "  if (code.bits == 2) {"
      , "    state = ~state;"
      , "    for (size_t i = 0; i < bytes.length; ++i) state = pudu_crc64_ecma_tbl[(state ^ bytes.bytes[i]) & 0xffU] ^ (state >> 8);"
      , "    return pudu_make(~state, 0);"
      , "  }"
      , "  if (code.bits == 3) {"
      , "    uint32_t held = (uint32_t)state;"
      , "    for (size_t i = 0; i < bytes.length; ++i) held = (held ^ bytes.bytes[i]) * UINT32_C(0x01000193);"
      , "    return pudu_make(held, 0);"
      , "  }"
      , "  for (size_t i = 0; i < bytes.length; ++i) state = (state ^ bytes.bytes[i]) * UINT64_C(0x100000001b3);"
      , "  return pudu_make(state, 0);"
      , "}"
      ])
  ]

{-| The register each byte leads to under a reflected polynomial. -}
crcTable :: Text -> Text -> Text -> Word64 -> [Text]
crcTable kind name wrap polynomial =
  ["static const " <> kind <> " " <> name <> "[256] = {"]
    <> [ "  " <> Text.intercalate ", " [wrap <> "(" <> Text.pack (show (register byte)) <> ")" | byte <- [start .. start + 7]] <> ","
       | start <- [0, 8 .. 248] ]
    <> ["};"]
 where
  register byte = iterate step byte !! 8
  step held
    | testBit held 0 = (held `shiftR` 1) `xor` polynomial
    | otherwise = held `shiftR` 1
