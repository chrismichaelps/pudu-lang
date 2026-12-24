#!/usr/bin/env bash
# Builds the search program for the browser: website/browser/.build/search.wasm,
# with the index it reads beside it.
#
#   website/browser/build.sh
#
# The compiler emits C11 and hands it to the system C compiler. A stand-in for
# that compiler, first on PATH, keeps a copy of the emitted file; the copy is
# then built for wasm32 against the small runtime beside this script.
#
# Environment, all optional:
#   PUDU      the compiler to build with (default: pudu on PATH)
#   LLVM_BIN  a folder with clang and wasm-ld (default: Homebrew's, then PATH)
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
out="$here/.build"
compiler="${PUDU:-pudu}"
homebrew="/opt/homebrew/opt/llvm@17/bin"

if [[ -n "${LLVM_BIN:-}" ]]; then llvm="$LLVM_BIN/"
elif [[ -x "$homebrew/wasm-ld" ]]; then llvm="$homebrew/"
else llvm=""
fi
for tool in clang wasm-ld; do
  if ! command -v "$llvm$tool" >/dev/null 2>&1; then
    echo "browser/build.sh: $llvm$tool is missing; set LLVM_BIN to a folder with clang and wasm-ld" >&2
    exit 1
  fi
done

rm -rf "$out"
mkdir -p "$out/bin"
native="$(command -v cc)"
for name in cc clang gcc; do
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    "for given in \"\$@\"; do case \"\$given\" in *.c) cp \"\$given\" \"$out/search.c\" ;; esac; done" \
    "exec \"$native\" \"\$@\"" > "$out/bin/$name"
  chmod 755 "$out/bin/$name"
done

# A kept product would skip the C compiler, and with it the copy.
PUDU_CACHE=off PATH="$out/bin:$PATH" "$compiler" build "$root/website/src/Browser.pudu" --native -o "$out/search"
if [[ ! -f "$out/search.c" ]]; then
  echo "browser/build.sh: the compiler handed over no C source" >&2
  exit 1
fi

flags=(--target=wasm32-unknown-unknown -std=c11 -O3 -flto -mbulk-memory -msimd128 -isystem "$here/libc" -fno-builtin-malloc)
"${llvm}clang" "${flags[@]}" -w -c "$out/search.c" -o "$out/search.o"
"${llvm}clang" "${flags[@]}" -Wall -Wextra -Werror -c "$here/runtime.c" -o "$out/runtime.o"
"${llvm}wasm-ld" --no-entry --gc-sections --strip-all -z stack-size=1048576 "$out/search.o" "$out/runtime.o" -o "$out/search.wasm"

"$compiler" run "$root/website/src/SearchIndex.pudu" "$root/website/data/api.json" "$out/search-index.txt"

echo "built search.wasm ($(wc -c < "$out/search.wasm" | tr -d ' ') bytes) and its index ($(wc -c < "$out/search-index.txt" | tr -d ' ') bytes)"
