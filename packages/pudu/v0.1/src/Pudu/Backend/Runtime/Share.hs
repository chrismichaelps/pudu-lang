{-| @Backend.Runtime.Share — how a value is held by more than one place, and by
    more than one thread: reference counts, claims on free text room, kept
    constants, and host calls made under the run gate. -}
module Pudu.Backend.Runtime.Share (parallelDefine, shareLines) where

import Data.Text (Text)

{-| Written before the runtime of a program whose threads run at once. -}
parallelDefine :: Text
parallelDefine = "#define PUDU_PARALLEL 1"

{-| Macros, so a program that uses only some of them compiles without a
    warning. -}
shareLines :: [Text]
shareLines =
  [ "#if defined(PUDU_PARALLEL)"
  , "/* Threads run at the same time, so counts are atomic. A count seen as one"
  , "   belongs to the reader alone: it needs no write to be given up, and the"
  , "   acquiring read sees every write made by the threads that let go before. */"
  , "#define pudu_share(count) ((void)__atomic_fetch_add(&(count), 1, __ATOMIC_RELAXED))"
  , "#define pudu_unshare(count) (pudu_sole(count) || __atomic_fetch_sub(&(count), 1, __ATOMIC_ACQ_REL) == 1)"
  , "#define pudu_sole(count) (__atomic_load_n(&(count), __ATOMIC_ACQUIRE) == 1)"
  , "/* Moves a written length forward unless another thread has moved it. */"
  , "#define pudu_claim(place, from, to) __atomic_compare_exchange_n(&(place), &(from), (to), 0, __ATOMIC_RELAXED, __ATOMIC_RELAXED)"
  , "#define pudu_claimed(place) __atomic_load_n(&(place), __ATOMIC_RELAXED)"
  , "/* The first thread to finish a constant publishes it. */"
  , "#define PUDU_KEPT(ready) __atomic_load_n(&(ready), __ATOMIC_ACQUIRE)"
  , "#define PUDU_KEEP(ready, ...) (pudu_host_enter(), ((ready) ? (void)0 : (void)((__VA_ARGS__), pudu_constants_arrange(), __atomic_store_n(&(ready), 1, __ATOMIC_RELEASE))), pudu_host_leave(), 0)"
  , "/* A host call that reaches state threads share runs under the gate. */"
  , "#define PUDU_HOSTED(...) __extension__ ({ pudu_host_enter(); __typeof__(__VA_ARGS__) pudu_hosted = (__VA_ARGS__); pudu_host_leave(); pudu_hosted; })"
  , "#else"
  , "#define pudu_share(count) ((void)((count) += 1))"
  , "#define pudu_unshare(count) (--(count) == 0)"
  , "#define pudu_sole(count) ((count) == 1)"
  , "#define pudu_claim(place, from, to) ((void)(from), (place) = (to), 1)"
  , "#define pudu_claimed(place) (place)"
  , "#define PUDU_KEPT(ready) (ready)"
  , "#define PUDU_KEEP(ready, ...) ((__VA_ARGS__), (ready) = 1, pudu_constants_arrange(), 0)"
  , "#define PUDU_HOSTED(...) (__VA_ARGS__)"
  , "#endif"
  ]
