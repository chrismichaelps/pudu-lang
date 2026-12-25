{-| @Pudu.Backend.Runtime.Text — owned text views, rendering and printing. -}
module Pudu.Backend.Runtime.Text (textRuntimeParts, textRuntimeDependencies) where

import Data.Text (Text)
import qualified Data.Text as Text

textRuntimeParts :: [(Text, [Text])]
textRuntimeParts =
  [ ("text",
      [ "/* A text is a view; owner is NULL for literal bytes. The owner's first"
      , "   used bytes are written; the rest up to capacity is free for the view"
      , "   that ends at used to grow into. */"
      , "typedef struct { size_t count, used, capacity; unsigned char bytes[]; } pudu_text_owner;"
      , "typedef struct { const unsigned char *bytes; size_t length; pudu_text_owner *owner; } pudu_text;"
      , "static inline void pudu_text_release(pudu_text text) {"
      , "  if (text.owner != NULL && pudu_unshare(text.owner->count)) free(text.owner);"
      , "}"
      ])
  , ("text_slot_store",
      [ "static inline void pudu_text_slot_store(pudu_text *destination, pudu_text next) {"
      , "  pudu_text_release(*destination);"
      , "  *destination = next;"
      , "}"
      ])
  , ("text_slot_move",
      [ "static inline void pudu_text_slot_move(pudu_text *destination, pudu_text *source) {"
      , "  pudu_text moved = *source;"
      , "  *source = (pudu_text){NULL, 0, NULL};"
      , "  pudu_text_slot_store(destination, moved);"
      , "}"
      ])
  , ("text_retain",
      [ "static inline pudu_text pudu_text_retain(pudu_text text) {"
      , "  if (text.owner != NULL) pudu_share(text.owner->count);"
      , "  return text;"
      , "}"
      ])
  , ("text_literal",
      [ "static inline pudu_text pudu_text_literal(const char *bytes, size_t length) {"
      , "  pudu_text text = {(const unsigned char *)bytes, length, NULL};"
      , "  return text;"
      , "}"
      ])
  , ("text_try_reserve",
      [ "/* Room for length bytes, filled by the caller before the text is read,"
      , "   and capacity bytes in all. */"
      , "static pudu_text pudu_text_try_reserve(size_t length, size_t capacity, unsigned char **bytes) {"
      , "  pudu_text_owner *owner;"
      , "  pudu_text text;"
      , "  if (capacity < length) capacity = length;"
      , "  if (capacity > (size_t)PTRDIFF_MAX - sizeof(pudu_text_owner)) return (pudu_text){0};"
      , "  owner = malloc(sizeof(pudu_text_owner) + (capacity == 0 ? 1 : capacity));"
      , "  if (owner == NULL) return (pudu_text){0};"
      , "  owner->count = 1;"
      , "  owner->used = length;"
      , "  owner->capacity = capacity;"
      , "  *bytes = owner->bytes;"
      , "  text.bytes = owner->bytes;"
      , "  text.length = length;"
      , "  text.owner = owner;"
      , "  return text;"
      , "}"
      ])
  , ("text_try_allocate",
      [ "static pudu_text pudu_text_try_allocate(size_t length, unsigned char **bytes) {"
      , "  return pudu_text_try_reserve(length, length, bytes);"
      , "}"
      ])
  , ("text_allocate",
      [ "static pudu_text pudu_text_allocate(size_t length, unsigned char **bytes) {"
      , "  pudu_text text = pudu_text_try_allocate(length, bytes);"
      , "  if (text.owner == NULL) pudu_memory_failure();"
      , "  return text;"
      , "}"
      ])
  , ("text_digit_pair",
      ([ "static pudu_text pudu_text_digit_pair(unsigned char left, unsigned char right) {"
       , "  static const unsigned char pairs[] =" ]
       <> [ "    \"" <> Text.concat [Text.pack (show first <> show second) | second <- [0 .. 9 :: Int]] <> "\""
          | first <- [0 .. 9 :: Int] ]
       <> [ "    ;"
          , "  if (left < '0' || left > '9' || right < '0' || right > '9') return (pudu_text){0};"
          , "  return (pudu_text){pairs + 2 * (10 * (left - '0') + (right - '0')), 2, NULL};"
          , "}" ]))
  , ("text_concat",
      [ "static pudu_text pudu_text_concat(pudu_text left, pudu_text right) {"
      , "  unsigned char *bytes;"
      , "  pudu_text text;"
      , "  if (right.length == 0) return pudu_text_retain(left);"
      , "  if (left.length == 0) return pudu_text_retain(right);"
      , "  if (left.length > SIZE_MAX - right.length) pudu_memory_failure();"
      , "  size_t length = left.length + right.length;"
      , "  if (left.owner != NULL && left.owner == right.owner && left.bytes + left.length == right.bytes)"
      , "    return pudu_text_retain((pudu_text){left.bytes, length, left.owner});"
      , "  /* A left side that ends where its owner's written bytes end grows in"
      , "     place: no other view reaches past used, so the free bytes are"
      , "     unclaimed. A later append from the same left finds used moved and"
      , "     copies instead. */"
      , "  int growing = left.owner != NULL && left.bytes + left.length == left.owner->bytes + pudu_claimed(left.owner->used);"
      , "  size_t used = growing ? (size_t)(left.bytes - left.owner->bytes) + left.length : 0;"
      , "  if (growing && right.length <= left.owner->capacity - used && pudu_claim(left.owner->used, used, used + right.length)) {"
      , "    memcpy(left.owner->bytes + used, right.bytes, right.length);"
      , "    return pudu_text_retain((pudu_text){left.bytes, length, left.owner});"
      , "  }"
      , "  if (left.length == 1 && right.length == 1) {"
      , "    text = pudu_text_digit_pair(left.bytes[0], right.bytes[0]);"
      , "    if (text.bytes != NULL) return text;"
      , "  }"
      , "  /* A text that is being grown is given room to double, so a run of"
      , "     appends copies each byte a bounded number of times. */"
      , "  size_t capacity = growing && length <= SIZE_MAX / 2 ? 2 * length : length;"
      , "  text = pudu_text_try_reserve(length, capacity, &bytes);"
      , "  if (text.owner == NULL) pudu_memory_failure();"
      , "  memcpy(bytes, left.bytes, left.length);"
      , "  memcpy(bytes + left.length, right.bytes, right.length);"
      , "  return text;"
      , "}"
      ])
  , ("text_compare",
      [ "/* Data.Text orders UTF-8 by bytes, which is scalar order. */"
      , "static inline int pudu_text_compare(pudu_text left, pudu_text right) {"
      , "  size_t shorter = left.length < right.length ? left.length : right.length;"
      , "  int order = shorter == 0 ? 0 : memcmp(left.bytes, right.bytes, shorter);"
      , "  if (order != 0) return order < 0 ? -1 : 1;"
      , "  return (left.length > right.length) - (left.length < right.length);"
      , "}"
      ])
  , ("text_show",
      [ "/* renderValue's quoting: only backslash, quote, tab and newline escape. */"
      , "static pudu_text pudu_text_show(pudu_text text) {"
      , "  size_t extra = 2, index;"
      , "  unsigned char *bytes;"
      , "  pudu_text shown;"
      , "  for (index = 0; index < text.length; ++index) {"
      , "    unsigned char byte = text.bytes[index];"
      , "    if (byte == '\\\\' || byte == '\"' || byte == '\\t' || byte == '\\n') {"
      , "      if (extra == SIZE_MAX) pudu_memory_failure();"
      , "      extra += 1;"
      , "    }"
      , "  }"
      , "  if (text.length > SIZE_MAX - extra) pudu_memory_failure();"
      , "  shown = pudu_text_allocate(text.length + extra, &bytes);"
      , "  *bytes++ = '\"';"
      , "  for (index = 0; index < text.length; ++index) {"
      , "    unsigned char byte = text.bytes[index];"
      , "    switch (byte) {"
      , "      case '\\\\': *bytes++ = '\\\\'; *bytes++ = '\\\\'; break;"
      , "      case '\"': *bytes++ = '\\\\'; *bytes++ = '\"'; break;"
      , "      case '\\t': *bytes++ = '\\\\'; *bytes++ = 't'; break;"
      , "      case '\\n': *bytes++ = '\\\\'; *bytes++ = 'n'; break;"
      , "      default: *bytes++ = byte;"
      , "    }"
      , "  }"
      , "  *bytes = '\"';"
      , "  return shown;"
      , "}"
      ])
  , ("text_copy",
      ([ "static pudu_text pudu_text_copy(const char *source, size_t length) {"
       , "  static const unsigned char single_bytes[] = {" ]
       <> [ "    " <> Text.intercalate ", " (map (Text.pack . show) [first .. first + 15]) <> ","
          | first <- [0, 16 .. 240 :: Int] ]
       <> [ "  };"
      , "  if (length == 0) return (pudu_text){single_bytes, 0, NULL};"
      , "  if (length == 1) return (pudu_text){single_bytes + (unsigned char)source[0], 1, NULL};"
      , "  if (length == 2) {"
      , "    pudu_text pair = pudu_text_digit_pair((unsigned char)source[0], (unsigned char)source[1]);"
      , "    if (pair.bytes != NULL) return pair;"
      , "  }"
      , "  unsigned char *bytes;"
      , "  pudu_text text = pudu_text_allocate(length, &bytes);"
      , "  memcpy(bytes, source, length);"
      , "  return text;"
      , "}"
      ]))
  , ("text_display_int",
      [ "static pudu_text pudu_text_display_int(pudu_int value) {"
      , "  char buffer[24], *end = buffer + sizeof buffer, *cursor = end;"
      , "  uint64_t magnitude = pudu_magnitude(value);"
      , "  do { *--cursor = (char)('0' + magnitude % 10); magnitude /= 10; } while (magnitude != 0);"
      , "  if (value.negative) *--cursor = '-';"
      , "  return pudu_text_copy(cursor, (size_t)(end - cursor));"
      , "}"
      ])
  , ("text_display_wide",
      [ "static pudu_text pudu_text_display_wide(pudu_wide_int value) {"
      , "  char buffer[41], *end = buffer + sizeof buffer, *cursor = end;"
      , "  pudu_word128 magnitude;"
      , "  value = pudu_wide_normal(value);"
      , "  magnitude = pudu_wide_magnitude(value);"
      , "  do {"
      , "    pudu_word128_division digit = pudu_word128_divide(magnitude, (pudu_word128){10, 0});"
      , "    *--cursor = (char)('0' + digit.remainder.low);"
      , "    magnitude = digit.quotient;"
      , "  } while (!pudu_word128_zero(magnitude));"
      , "  if (value.negative) *--cursor = '-';"
      , "  return pudu_text_copy(cursor, (size_t)(end - cursor));"
      , "}"
      ])
  , ("text_display_float",
      [ "static pudu_text pudu_text_display_float(uint64_t bits) {"
      , "  char buffer[32];"
      , "  size_t count = pudu_format_float64(bits, buffer);"
      , "  return pudu_text_copy(buffer, count);"
      , "}"
      ])
  , ("fail_text",
      [ "/* A refusal whose message is only known when it happens, such as one naming"
      , "   the variant a value turned out to be. The bytes are copied first: frame"
      , "   cleanup runs before printing and may release the text they came from. */"
      , "static void pudu_fail_text(const pudu_site *site, pudu_text message) {"
      , "  /* Nothing to copy: the report prints the placeholder for an empty message. */"
      , "  if (message.length == 0)"
      , "    pudu_fail_report(site, NULL, 0, site->help, site->help == NULL ? 0 : strlen(site->help), NULL);"
      , "  char *copy = malloc(message.length);"
      , "  if (copy == NULL) pudu_memory_failure();"
      , "  if (message.length != 0) memcpy(copy, message.bytes, message.length);"
      , "  pudu_fail_report(site, copy, message.length, site->help, site->help == NULL ? 0 : strlen(site->help), copy);"
      , "}"
      ])
  , ("fail_text_caller",
      [ "/* A builtin body's refusal, pointing at the value call that reached it."
      , "   Only the code and help are its own. */"
      , "static void pudu_fail_text_caller(const pudu_site *caller, const char *code, const char *help, pudu_text message) {"
      , "  pudu_site site;"
      , "  if (caller == NULL) abort();"
      , "  site = *caller;"
      , "  site.code = code;"
      , "  site.help = help;"
      , "  pudu_fail_text(&site, message);"
      , "}"
      ])
  , ("fail_text_help",
      [ "/* Same, with help that names something only known now, like a length. */"
      , "static void pudu_fail_text_help(const pudu_site *site, pudu_text message, pudu_text help) {"
      , "  if (help.length > SIZE_MAX - message.length) pudu_memory_failure();"
      , "  size_t total = message.length + help.length;"
      , "  char *copy = malloc(total == 0 ? 1 : total);"
      , "  if (copy == NULL) pudu_memory_failure();"
      , "  if (message.length != 0) memcpy(copy, message.bytes, message.length);"
      , "  if (help.length != 0) memcpy(copy + message.length, help.bytes, help.length);"
      , "  pudu_fail_report(site, copy, message.length, copy + message.length, help.length, copy);"
      , "}"
      ])
  , ("print_text",
      [ "static inline void pudu_print_text(pudu_text text) {"
      , "  if (text.length != 0) (void)fwrite(text.bytes, 1, text.length, stdout);"
      , "  (void)fputc('\\n', stdout);"
      , "  (void)fflush(stdout);"
      , "}"
      ])
  ]

textRuntimeDependencies :: Text -> [Text]
textRuntimeDependencies name = maybe [] id (lookup name
  [ ("text_literal", ["text"])
  , ("fail_text", ["fail", "text", "memory_failure"])
  , ("fail_text_caller", ["fail_text"])
  , ("fail_text_help", ["fail", "text", "memory_failure"])
  , ("text_retain", ["text"])
  , ("text_slot_store", ["text"])
  , ("text_slot_move", ["text_slot_store"])
  , ("text_try_reserve", ["text"])
  , ("text_try_allocate", ["text_try_reserve"])
  , ("text_allocate", ["text_try_allocate", "memory_failure"])
  , ("text_digit_pair", ["text"])
  , ("text_concat", ["text_try_reserve", "memory_failure", "text_retain", "text_digit_pair"])
  , ("text_compare", ["text"])
  , ("text_show", ["text_allocate"])
  , ("text_copy", ["text_allocate", "text_digit_pair"])
  , ("text_display_int", ["text_copy", "magnitude"])
  , ("text_display_wide", ["text_copy", "wide_normal", "wide_magnitude", "word128_divide", "word128_zero"])
  , ("text_display_float", ["text_copy", "float_format"])
  , ("print_text", ["text"])
  ])
