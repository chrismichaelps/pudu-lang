{-| @Backend.Runtime.Kernel.Checksum — CRC-32, CRC-32C, CRC-64 and FNV-1a, chained from a
    previous result. -}
module Pudu.Backend.Runtime.Kernel.Checksum (checksumKernelParts) where

import Data.Text (Text)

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
      , "static uint32_t pudu_crc32_ieee_tbl[256];"
      , "static uint32_t pudu_crc32_cast_tbl[256];"
      , "static uint64_t pudu_crc64_ecma_tbl[256];"
      , "static volatile int pudu_crc_tbl_ready = 0;"
      , "static void pudu_crc_tbl_init(void) {"
      , "  if (pudu_crc_tbl_ready) return;"
      , "  for (uint32_t i = 0; i < 256U; ++i) {"
      , "    uint32_t c1 = i, c2 = i;"
      , "    uint64_t c64 = (uint64_t)i;"
      , "    for (int b = 0; b < 8; ++b) {"
      , "      c1  = (c1  & 1U)   != 0 ? (c1  >> 1) ^ UINT32_C(0xedb88320) : (c1  >> 1);"
      , "      c2  = (c2  & 1U)   != 0 ? (c2  >> 1) ^ UINT32_C(0x82f63b78) : (c2  >> 1);"
      , "      c64 = (c64 & 1ULL) != 0 ? (c64 >> 1) ^ UINT64_C(0xc96c5795d7870f42) : (c64 >> 1);"
      , "    }"
      , "    pudu_crc32_ieee_tbl[i] = c1;"
      , "    pudu_crc32_cast_tbl[i] = c2;"
      , "    pudu_crc64_ecma_tbl[i] = c64;"
      , "  }"
      , "  pudu_crc_tbl_ready = 1;"
      , "}"
      , "static pudu_int pudu_checksum(pudu_int code, pudu_int previous, pudu_box *message) {"
      , "  pudu_text bytes = message->fields[0].text;"
      , "  uint64_t state = previous.bits;"
      , "  if (code.bits <= 1) {"
      , "    pudu_crc_tbl_init();"
      , "    const uint32_t *tbl = code.bits == 0 ? pudu_crc32_ieee_tbl : pudu_crc32_cast_tbl;"
      , "    uint32_t held = ~(uint32_t)state;"
      , "    for (size_t i = 0; i < bytes.length; ++i) held = tbl[(held ^ bytes.bytes[i]) & 0xffU] ^ (held >> 8);"
      , "    return pudu_make((uint32_t)~held, 0);"
      , "  }"
      , "  if (code.bits == 2) {"
      , "    pudu_crc_tbl_init();"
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
