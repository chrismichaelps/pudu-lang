{-| @Backend.Runtime.Host.Numeric — the built-in `Int` and `Float64` methods
    that are not a float kernel, as C parts. Each answers what the evaluator
    answers for the same operands; a refusal is a separate test part the
    lowering guards with. -}
module Pudu.Backend.Runtime.Host.Numeric (hostNumericParts) where

import Data.Text (Text)

hostNumericParts :: [(Text, [Text], [Text])]
hostNumericParts =
  [ ("host_int_abs_fits", ["kernel_signed", "kernel_int"],
      [ "static inline int pudu_host_int_abs_fits(pudu_int n) { return pudu_kernel_signed(n.bits) != INT64_MIN; }" ])
  , ("host_int_abs", ["kernel_signed", "kernel_int"],
      [ "static inline pudu_int pudu_host_int_abs(pudu_int n) {"
      , "  int64_t v = pudu_kernel_signed(n.bits);"
      , "  return pudu_kernel_int(v < 0 ? -v : v);"
      , "}" ])
  , ("host_int_signum", ["kernel_signed", "kernel_int"],
      [ "static inline pudu_int pudu_host_int_signum(pudu_int n) {"
      , "  int64_t v = pudu_kernel_signed(n.bits);"
      , "  return pudu_kernel_int((v > 0) - (v < 0));"
      , "}" ])
  , ("host_int_min", ["kernel_signed", "kernel_int"],
      [ "static inline pudu_int pudu_host_int_min(pudu_int a, pudu_int b) {"
      , "  return pudu_kernel_signed(b.bits) < pudu_kernel_signed(a.bits) ? b : a;"
      , "}" ])
  , ("host_int_max", ["kernel_signed", "kernel_int"],
      [ "static inline pudu_int pudu_host_int_max(pudu_int a, pudu_int b) {"
      , "  return pudu_kernel_signed(b.bits) > pudu_kernel_signed(a.bits) ? b : a;"
      , "}" ])
  , ("host_int_clamp", ["kernel_signed", "kernel_int"],
      [ "/* Below the lower bound answers it; otherwise the smaller of the value and the upper bound. */"
      , "static inline pudu_int pudu_host_int_clamp(pudu_int n, pudu_int lower, pudu_int upper) {"
      , "  int64_t v = pudu_kernel_signed(n.bits);"
      , "  if (v < pudu_kernel_signed(lower.bits)) return lower;"
      , "  return pudu_kernel_signed(upper.bits) < v ? upper : n;"
      , "}" ])
  , ("host_int_power", [],
      [ "/* Repeated squaring; reports whether every step fit in 64 bits. */"
      , "static int pudu_host_int_power(int64_t base, int64_t exponent, int64_t *out) {"
      , "  int64_t result = 1;"
      , "  while (exponent > 0) {"
      , "    if (exponent & 1) { if (__builtin_mul_overflow(result, base, &result)) return 0; }"
      , "    exponent >>= 1;"
      , "    if (exponent > 0 && __builtin_mul_overflow(base, base, &base)) return 0;"
      , "  }"
      , "  *out = result;"
      , "  return 1;"
      , "}" ])
  , ("host_int_pow_fits", ["host_int_power", "kernel_signed"],
      [ "static inline int pudu_host_int_pow_fits(pudu_int n, pudu_int e) {"
      , "  int64_t out;"
      , "  return pudu_host_int_power(pudu_kernel_signed(n.bits), pudu_kernel_signed(e.bits), &out);"
      , "}" ])
  , ("host_int_pow", ["host_int_power", "kernel_signed", "kernel_int"],
      [ "static inline pudu_int pudu_host_int_pow(pudu_int n, pudu_int e) {"
      , "  int64_t out = 1;"
      , "  (void)pudu_host_int_power(pudu_kernel_signed(n.bits), pudu_kernel_signed(e.bits), &out);"
      , "  return pudu_kernel_int(out);"
      , "}" ])
  , ("host_int_radix", ["kernel_signed", "text_copy"],
      [ "/* The radix is clamped to 2 through 36; digits are lower case. */"
      , "static pudu_text pudu_host_int_radix(pudu_int n, pudu_int radix) {"
      , "  static const char digits[] = \"0123456789abcdefghijklmnopqrstuvwxyz\";"
      , "  int64_t wanted = pudu_kernel_signed(radix.bits);"
      , "  uint64_t base = (uint64_t)(wanted < 2 ? 2 : wanted > 36 ? 36 : wanted);"
      , "  int64_t v = pudu_kernel_signed(n.bits);"
      , "  uint64_t magnitude = v < 0 ? UINT64_C(0) - (uint64_t)v : (uint64_t)v;"
      , "  char buffer[66], *end = buffer + sizeof buffer, *cursor = end;"
      , "  do { *--cursor = digits[magnitude % base]; magnitude /= base; } while (magnitude != 0);"
      , "  if (v < 0) *--cursor = '-';"
      , "  return pudu_text_copy(cursor, (size_t)(end - cursor));"
      , "}" ])
  , ("host_float_is_nan", ["host_math", "float_decode"],
      [ "static inline int pudu_host_float_is_nan(uint64_t x) { return isnan(pudu_float_decode(x)) != 0; }" ])
  , ("host_float_is_finite", ["host_math", "float_decode"],
      [ "static inline int pudu_host_float_is_finite(uint64_t x) { return isfinite(pudu_float_decode(x)) != 0; }" ])
  , ("host_float_round_whole", ["host_math", "float_decode"],
      [ "/* Whether the float, rounded half away from zero, is an Int. */"
      , "static inline int pudu_host_float_round_whole(uint64_t x) {"
      , "  double near = round(pudu_float_decode(x));"
      , "  return near >= -9223372036854775808.0 && near < 9223372036854775808.0;"
      , "}" ])
  , ("host_float_round_to_int", ["host_math", "float_decode", "kernel_int"],
      [ "static inline pudu_int pudu_host_float_round_to_int(uint64_t x) {"
      , "  return pudu_kernel_int((int64_t)round(pudu_float_decode(x)));"
      , "}" ])
  , ("host_float_fixed", ["host_math", "float_decode", "kernel_signed", "text_copy"],
      [ "/* Exactly the clamped count of fraction digits, rounded as the platform formatter rounds. */"
      , "static pudu_text pudu_host_float_fixed(uint64_t x, pudu_int digits) {"
      , "  double value = pudu_float_decode(x);"
      , "  int64_t wanted = pudu_kernel_signed(digits.bits);"
      , "  int places = (int)(wanted < 0 ? 0 : wanted > 64 ? 64 : wanted);"
      , "  char buffer[400];"
      , "  if (isnan(value)) return pudu_text_copy(\"NaN\", 3);"
      , "  if (isinf(value)) return value > 0 ? pudu_text_copy(\"Infinity\", 8) : pudu_text_copy(\"-Infinity\", 9);"
      , "  int written = snprintf(buffer, sizeof buffer, \"%.*f\", places, value);"
      , "  return pudu_text_copy(buffer, written < 0 ? 0 : (size_t)written);"
      , "}" ])
  ]
