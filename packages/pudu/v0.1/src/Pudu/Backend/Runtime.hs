{-| @Pudu.Backend.Runtime — the C runtime every natively built program
    carries inside it.

    The text is owned here as Haskell so the compiler ships self-contained:
    no data file to locate at run time, no include beyond the C standard
    library. The rendering matches [[Pudu.Diagnostic.Render]] exactly — the
    headline, the location line, the gutter and excerpt, the caret, and the
    help line — and [[Pudu.Backend.Emit]] bakes the site data from the same
    Haskell sources, so native refusals read byte-for-byte like interpreted
    ones. Checked helpers are defined for every input, including
    `INT64_MIN / -1` and `INT64_MIN` negation, which would be undefined
    behaviour in plain C and are refusals in Pudu.

    The runtime is a list of named parts, not one blob: [[Pudu.Backend.Emit]]
    emits only the parts a program's operations actually call. An unused
    `static inline` function still draws `-Wunused-function` from clang under
    `-Wall -Wextra`, and the toolchain contract is that a native build is
    warning-free, so dead helpers cannot be written at all.
-}
module Pudu.Backend.Runtime
  ( RuntimePart (..)
  , runtimeRevision
  , runtimeParts
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Runtime.Aggregate (aggregateRuntimeParts)
import Pudu.Backend.Runtime.Char (charRuntimeParts)
import Pudu.Backend.Runtime.Integer.Big.Operations (bigOperationRuntimeParts)
import Pudu.Backend.Runtime.Decimal.Value (decimalValueRuntimeParts)
import Pudu.Backend.Runtime.Decimal.Operations (decimalOperationRuntimeParts)
import Pudu.Backend.Runtime.Float (floatRuntimeParts)
import Pudu.Backend.Runtime.Integer (integerRuntimeParts)
import Pudu.Backend.Runtime.Process (processIoLines, waitWritableLines)
import Pudu.Backend.Runtime.Output (outputRuntimeParts)
import Pudu.Backend.Runtime.Text (textRuntimeParts)
import Pudu.Backend.Runtime.Text.Case (textCaseRuntimeParts)
import Pudu.Backend.Runtime.Text.Number (textNumberRuntimeParts)
import Pudu.Backend.Runtime.Text.Methods (textMethodRuntimeParts)
import Pudu.Backend.Runtime.Share (shareLines)
import Pudu.Comptime.Limits (callDepthLimit)
import Pudu.Diagnostic.Host (memoryFailureMessage)

{-| The runtime contract revision baked into every generated program's header
    comment. It changes only when the runtime's behaviour or interface does. -}
runtimeRevision :: Text
runtimeRevision = "27"

{-| @Backend.Runtime.Part — one named, self-contained piece of the runtime.

    The name is what [[Pudu.Backend.Emit]] selects on; the lines are written in
    order, with a blank line after each selected part. Parts are independent:
    a part never calls a helper outside itself except where its lines show it
    (`pudu_fail` is a prerequisite of every checked helper, and emission
    selects the whole prerequisite set together). -}
data RuntimePart = RuntimePart
  { runtimePartName :: !Text
  , runtimePartLines :: ![Text]
  }

{-| Every runtime part, in emission order. -}
runtimeParts :: [RuntimePart]
runtimeParts =
  [ RuntimePart "prelude" preludeLines
  , RuntimePart "share" shareLines
  , RuntimePart "process_io" processIoLines
  , RuntimePart "wait_writable" waitWritableLines
  , RuntimePart "error_io" errorIoLines
  , RuntimePart "site" siteLines
  , RuntimePart "colored" coloredLines
  , RuntimePart "cleanup"
      [ "static void (*pudu_cleanup_hook)(void) = NULL;"
      , "static void (*pudu_process_cleanup_hook)(void) = NULL;" ]
  -- Apart from cleanup: only a failure reads it, and memory failures do not.
  , RuntimePart "blame"
      [ "/* Where a failure in the running frame should point instead of its own site. */"
      , "static const pudu_site *(*pudu_blame_hook)(void) = NULL;" ]
  , RuntimePart "fail" failLines
  , RuntimePart "memory_failure" memoryFailureLines
  , RuntimePart "call_depth" callDepthLines
  ] <> map (uncurry RuntimePart) (integerRuntimeParts <> decimalValueRuntimeParts <> floatRuntimeParts <> textRuntimeParts <> textMethodRuntimeParts <> textCaseRuntimeParts <> textNumberRuntimeParts <> bigOperationRuntimeParts <> decimalOperationRuntimeParts <> charRuntimeParts <> aggregateRuntimeParts <> outputRuntimeParts) <>
  [ RuntimePart "print_int" printIntLines
  , RuntimePart "print_bool" printBoolLines
  , RuntimePart "print_str" printStrLines
  , RuntimePart "status" statusLines
  ]

preludeLines :: [Text]
preludeLines =
  [ "/* pudu native runtime revision " <> runtimeRevision <> " */"
  , ""
  , "/* The host parts read clocks, files and threads the C standard leaves out. */"
  , "#if defined(__linux__)"
  , "#ifndef _DEFAULT_SOURCE"
  , "#define _DEFAULT_SOURCE 1"
  , "#endif"
  , "#ifndef _POSIX_C_SOURCE"
  , "#define _POSIX_C_SOURCE 200809L"
  , "#endif"
  , "#endif"
  , ""
  , "#include <inttypes.h>"
  , "#include <stdint.h>"
  , "#include <signal.h>"
  , "#include <stdio.h>"
  , "#include <stdlib.h>"
  , "#include <string.h>"
  , ""
  , "#if defined(_WIN32)"
  , "#include <io.h>"
  , "#define PUDU_ISATTY _isatty"
  , "#else"
  , "#include <unistd.h>"
  , "#define PUDU_ISATTY isatty"
  , "#endif"
  ]

{-| A report to a standard error nobody reads ends the way the interpreter's
    does on the same platform. On Linux the interpreter's runtime keeps
    SIGPIPE ignored, so its write fails and it exits 1; elsewhere the broken
    pipe's default action ends it, and the report restores that action. -}
errorIoLines :: [Text]
errorIoLines =
  [ "static inline void pudu_prepare_error_io(void) {"
  , "#if defined(SIGPIPE) && !defined(__linux__)"
  , "  (void)signal(SIGPIPE, SIG_DFL);"
  , "#endif"
  , "  (void)pudu_wait_writable(2);"
  , "}"
  ]

siteLines :: [Text]
siteLines =
  [ "/* One refusal site: the operation's span as the interpreter sees it. */"
  , "typedef struct {"
  , "  const char *file;"
  , "  int line;"
  , "  int column;"
  , "  const char *code;"
  , "  const char *message;"
  , "  const char *help;"
  , "  const char *line_text;"
  , "  int caret_indent;"
  , "  int caret_width;"
  , "  int multiline;"
  , "  int has_excerpt;"
  , "  /* Rendered note lines for a span generated from a derive, or NULL. */"
  , "  const char *notes;"
  , "} pudu_site;"
  ]

coloredLines :: [Text]
coloredLines =
  [ "static inline int pudu_colored(void) {"
  , "  return PUDU_ISATTY(1) && getenv(\"NO_COLOR\") == NULL;"
  , "}"
  ]

failLines :: [Text]
failLines =
  [ "/* A started thread's failure ends that thread, not the program. */"
  , "static void (*pudu_callback_trap_hook)(const pudu_site *, const char *, size_t, void *) = NULL;"
  , "static void (*pudu_trap_hook)(const char *message, size_t length, void *owned_payload) = NULL;"
  , "static _Thread_local void (*pudu_report_capture_hook)(const pudu_site *, const char *, size_t,"
  , "    const char *, size_t, const char *, size_t, void *) = NULL;"
  , "/* One diagnostic as the interpreter renders it: severity and code, the"
  , "   message, the location with its excerpt, then a note and a help line"
  , "   when given. The message is written by length, so it may hold any byte. */"
  , "static void pudu_render_report(const char *severity, const char *tint, const char *code, const pudu_site *where,"
  , "    const char *message, size_t length, const char *note, size_t note_length, const char *help, size_t help_length) {"
  , "  int colored = pudu_colored();"
  , "  int index;"
  , "  if (colored) fputs(tint, stderr);"
  , "  fprintf(stderr, \"%s[%s]\", severity, code);"
  , "  if (colored) fputs(\"\\x1b[0m\", stderr);"
  , "  fputs(\": \", stderr);"
  , "  /* An empty message reads as the interpreter's placeholder for one. */"
  , "  if (length != 0) fwrite(message, 1, length, stderr);"
  , "  else fprintf(stderr, \"compiler diagnostic %s\", code);"
  , "  fputc('\\n', stderr);"
  , "  fprintf(stderr, \"  --> %s:%d:%d\\n\", where->file, where->line, where->column);"
  , "  if (where->has_excerpt) {"
  , "    char gutter[24];"
  , "    int width;"
  , "    snprintf(gutter, sizeof gutter, \"%d\", where->line);"
  , "    width = (int)strlen(gutter);"
  , "    fprintf(stderr, \" %*s |\\n\", width, \"\");"
  , "    fprintf(stderr, \" %s | %s\\n\", gutter, where->line_text);"
  , "    fprintf(stderr, \" %*s | \", width, \"\");"
  , "    if (colored) fputs(tint, stderr);"
  , "    for (index = 0; index < where->caret_indent; index += 1) fputc(' ', stderr);"
  , "    for (index = 0; index < where->caret_width; index += 1) fputc('^', stderr);"
  , "    if (colored) fputs(\"\\x1b[0m\", stderr);"
  , "    if (where->multiline) fputs(\" ...\", stderr);"
  , "    fputc('\\n', stderr);"
  , "  }"
  , "  if (where->notes != NULL) fputs(where->notes, stderr);"
  , "  if (note != NULL) {"
  , "    fputs(\"   = note: \", stderr);"
  , "    if (note_length != 0) fwrite(note, 1, note_length, stderr);"
  , "    fputc('\\n', stderr);"
  , "  }"
  , "  if (help != NULL) {"
  , "    fputs(\"   = \", stderr);"
  , "    if (colored) fputs(\"\\x1b[36m\", stderr);"
  , "    fputs(\"help\", stderr);"
  , "    if (colored) fputs(\"\\x1b[0m\", stderr);"
  , "    fputs(\": \", stderr);"
  , "    if (help_length != 0) fwrite(help, 1, help_length, stderr);"
  , "    fputc('\\n', stderr);"
  , "  }"
  , "  fflush(stderr);"
  , "}"
  , "/* Print the refusal and leave with the interpreter's status for one. */"
  , "static _Noreturn void pudu_fail_noted(const pudu_site *site, const char *message, size_t length,"
  , "    const char *note, size_t note_length, const char *help, size_t help_length, void *owned_payload) {"
  , "  /* Read before cleanup: it frees the frame that knows its caller. */"
  , "  const pudu_site *where = site;"
  , "  if (pudu_report_capture_hook != NULL)"
  , "    pudu_report_capture_hook(site, message, length, note, note_length, help, help_length, owned_payload);"
  , "  if (pudu_callback_trap_hook != NULL) pudu_callback_trap_hook(site, message, length, owned_payload);"
  , "  if (pudu_trap_hook != NULL) pudu_trap_hook(message, length, owned_payload);"
  , "  if (pudu_blame_hook != NULL && pudu_blame_hook() != NULL) where = pudu_blame_hook();"
  , "  if (pudu_cleanup_hook != NULL) pudu_cleanup_hook();"
  , "  if (pudu_process_cleanup_hook != NULL) pudu_process_cleanup_hook();"
  , "  pudu_prepare_error_io();"
  , "  pudu_render_report(\"error\", \"\\x1b[31m\", site->code, where, message, length, note, note_length, help, help_length);"
  , "  free(owned_payload);"
  , "  /* Exit may flush stdout again after a failed print. */"
  , "  pudu_prepare_io();"
  , "  exit(1);"
  , "}"
  , "static _Noreturn void pudu_fail_report(const pudu_site *site, const char *message, size_t length, const char *help, size_t help_length, void *owned_payload) {"
  , "  pudu_fail_noted(site, message, length, NULL, 0, help, help_length, owned_payload);"
  , "}"
  , "static void pudu_fail_message(const pudu_site *site, const char *message, size_t length) {"
  , "  pudu_fail_report(site, message, length, site->help, site->help == NULL ? 0 : strlen(site->help), NULL);"
  , "}"
  , "static inline void pudu_fail(const pudu_site *site) {"
  , "  pudu_fail_message(site, site->message, strlen(site->message));"
  , "}"
  ]

memoryFailureLines :: [Text]
memoryFailureLines =
  [ "static _Noreturn void pudu_memory_failure(void) {"
  , "  if (pudu_cleanup_hook != NULL) pudu_cleanup_hook();"
  , "  if (pudu_process_cleanup_hook != NULL) pudu_process_cleanup_hook();"
  , "  pudu_prepare_error_io();"
  , "  fputs(\"" <> Text.pack memoryFailureMessage <> "\\n\", stderr);"
  , "  fflush(stderr);"
  , "  pudu_prepare_io();"
  , "  exit(1);"
  , "}"
  ]

{-| The evaluator's call-depth bound, as the evaluator counts it: the entry
    runs at depth 1, the check is `depth > limit` *before* the increment, and
    the refusal lands on the call's own site. The bound is written from
    [[Pudu.Comptime.Limits]] so the runtime and the evaluator cannot drift. -}
callDepthLines :: [Text]
callDepthLines =
  [ "/* The evaluator's call-depth bound; the entry starts at depth 1. */"
  , "static int64_t pudu_depth = 0;"
  , ""
  , "static inline void pudu_enter(const pudu_site *site) {"
  , "  if (pudu_depth > " <> Text.pack (show callDepthLimit) <> ") pudu_fail(site);"
  , "  pudu_depth += 1;"
  , "}"
  ]

printIntLines :: [Text]
printIntLines =
  [ "static inline void pudu_print_int(pudu_int value) {"
  , "  printf(\"%s%\" PRIu64 \"\\n\", value.negative ? \"-\" : \"\", pudu_magnitude(value));"
  , "  fflush(stdout);"
  , "}"
  ]

printBoolLines :: [Text]
printBoolLines =
  [ "static inline void pudu_print_bool(int value) {"
  , "  fputs(value ? \"true\\n\" : \"false\\n\", stdout);"
  , "  fflush(stdout);"
  , "}"
  ]

printStrLines :: [Text]
printStrLines =
  [ "static inline void pudu_print_str(const char *bytes, size_t length) {"
  , "  fwrite(bytes, 1, length, stdout);"
  , "  fputc('\\n', stdout);"
  , "  fflush(stdout);"
  , "}"
  ]

statusLines :: [Text]
statusLines =
  [ "/* The interpreter's exit-status clamp: 0 stays 0, everything else is 1..255. */"
  , "static inline int pudu_status(pudu_int value) {"
  , "  if (value.bits == 0) return 0;"
  , "  if (value.negative) return 1;"
  , "  if (value.bits > 255) return 255;"
  , "  return (int)value.bits;"
  , "}"
  ]
