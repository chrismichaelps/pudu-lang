#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
musl_runtime="${PUDU_LAMBDA_RUNTIME:-$root/dist/pudu-musl-lambda-x86_64}"
musl_loader="${PUDU_MUSL_LOADER:-$root/dist/ld-musl-x86_64.so.1}"
musl_library_dir="${PUDU_MUSL_LIBRARY_DIR:-$(dirname "$musl_loader")}"
musl_libraries=(libffi.so.8 libz.so.1 libncursesw.so.6 libgmp.so.10)
compiler="${PUDU:-pudu}"
output="$root/website/.vercel/output"
function_dir="$output/functions/dynamic.func"
search_index="$function_dir/website/data/search-index.pudu-data"
examples_dir="$function_dir/website/playground/examples"
packages_data="$root/website/data/packages"
packages_path="$output/.no-packages"

if [[ -z "${PUDU_SITE_URL:-}" ]]; then
  echo "set PUDU_SITE_URL to the canonical HTTPS origin" >&2
  exit 1
fi
site_url_json="${PUDU_SITE_URL//\\/\\\\}"
site_url_json="${site_url_json//\"/\\\"}"

# The site is built on the mediator, log, and validator packages its lock names.
# They are fetched into website/deps exactly as locked; nothing newer is taken.
(cd "$root/website" && "$compiler" install --locked)

# The playground's runner is named at build time because it is an address or
# a mode, not a secret. `local` runs programs inside the function, confined: the
# function carries the compiler, the standard library, and the sandbox, and the
# sandbox gives each program an emptied environment and the runtime's
# confinement. A runner's https:// address sends programs elsewhere instead;
# its shared secret is a project environment variable, PUDU_PLAYGROUND_TOKEN,
# which the platform gives the function when it runs, and is never written into
# the build output.
playground_runner="${PUDU_PLAYGROUND_RUNNER:-local}"
case "$playground_runner" in
  off|local|https://*) ;;
  *)
    echo "PUDU_PLAYGROUND_RUNNER must be off, local, or a runner's https:// address for a deployment" >&2
    exit 1
    ;;
esac
runner_json="${playground_runner//\\/\\\\}"
runner_json="${runner_json//\"/\\\"}"

# The function is the site itself: `website/src/Function.pudu` serving
# `Web.Dynamic`, with the same ranking and pages as the static half. Its runtime
# is linked against musl and carried with the matching loader beside it, so it
# starts whatever C library the platform has.
if [[ ! -f "$musl_runtime" ]]; then
  echo "no Lambda musl runtime at $musl_runtime" >&2
  echo "  build one with scripts/build-musl-runtime.sh, or set PUDU_LAMBDA_RUNTIME" >&2
  exit 1
fi
if [[ ! -f "$musl_loader" ]]; then
  echo "no packaged musl loader at $musl_loader" >&2
  echo "  build one with scripts/build-musl-runtime.sh, or set PUDU_MUSL_LOADER" >&2
  exit 1
fi
for dependency in "${musl_libraries[@]}"; do
  if [[ ! -f "$musl_library_dir/$dependency" ]]; then
    echo "no packaged musl library at $musl_library_dir/$dependency" >&2
    echo "  build the runtime package with scripts/build-musl-runtime.sh" >&2
    exit 1
  fi
done

rm -rf "$output"
mkdir -p "$function_dir/website/data" "$examples_dir" "$output/static"
if [[ "${PUDU_PACKAGES_FROM_GITHUB:-1}" != "0" ]]; then
  node "$root/website/scripts/generate-packages.mjs" --out "$packages_data" --pudu "$compiler"
  if [[ -f "$packages_data/packages.json" ]]; then
    packages_path="$packages_data"
    mkdir -p "$function_dir/website/data/packages"
    cp "$packages_data/packages.json" "$function_dir/website/data/packages/packages.json"
    # The function answers every package page, so it carries what those pages
    # read: the latest release's files, API catalogues, and discussions.
    for part in files docs discussions; do
      if [[ -d "$packages_data/$part" ]]; then cp -R "$packages_data/$part" "$function_dir/website/data/packages/$part"; fi
    done
    if [[ -d "$packages_data/avatars" ]]; then
      mkdir -p "$output/static/packages"
      cp -R "$packages_data/avatars" "$output/static/packages/avatars"
    fi
  fi
fi
cp "$musl_loader" "$function_dir/ld-musl-x86_64.so.1"
for dependency in "${musl_libraries[@]}"; do
  cp "$musl_library_dir/$dependency" "$function_dir/$dependency"
done

# The search dialog's program is built for the browser first, then every asset
# is written below one directory named by the digest of them all. The pages, and
# the function that renders the rest of them, are told that name.
PUDU="$compiler" "$root/website/browser/build.sh"
asset_version="$("$compiler" run "$root/website/src/AssetBuild.pudu" "$output/static" | tail -n 1)"
if [[ ! -d "$output/static/assets/$asset_version" || -z "$asset_version" ]]; then
  echo "the assets were not written" >&2
  exit 1
fi

# The complete documentation catalogue drives static generation. The function's
# search route reads the same small index the search dialog does.
cp "$root/website/browser/.build/search-index.txt" "$search_index"
chmod 644 "$search_index" 2>/dev/null || true

# The playground's examples are read by the function as they are by the site:
# once, before the first invocation. They are its menu, and a shared or posted
# program is recognised as one of them.
cp "$root/website/playground/examples/"*.pudu "$examples_dir/"
chmod 644 "$examples_dir/"*.pudu 2>/dev/null || true

# A custom runtime is started by running `bootstrap`, so the artefact is named
# that. The compiler attaching the program must be the same version of Pudu as
# the runtime it is attached to; both come from this checkout.
"$compiler" build "$root/website/src/Function.pudu" \
  -o "$function_dir/bootstrap" \
  --runtime "$musl_runtime"
chmod 755 "$function_dir/bootstrap" "$function_dir/ld-musl-x86_64.so.1"

# What the function runs a reader's program with: the same runtime, as the
# compiler, beside the library it reads and the sandbox that confines it.
if [[ "$playground_runner" == local ]]; then
  cp "$musl_runtime" "$function_dir/pudu"
  cp -R "$root/packages/pudu/v0.1/lib" "$function_dir/lib"
  # A reader's program starts in an empty directory, so what it needs of the
  # library is checked here once instead of in every run. A run names its
  # program Main.pudu, so each example is prepared under that name.
  prepared="$(mktemp -d)"
  for example in "$root/website/playground/examples/"*.pudu; do
    name="$(basename "$example" .pudu)"
    mkdir "$prepared/$name"
    cp "$example" "$prepared/$name/Main.pudu"
  done
  PUDU_LIB="$function_dir/lib" "$compiler" prepare "$prepared"/*/Main.pudu
  cp "$root/website/playground/sandbox.sh" "$function_dir/website/playground/sandbox.sh"
  chmod 755 "$function_dir/pudu" "$function_dir/website/playground/sandbox.sh"
  chmod -R a+rX "$function_dir/lib"
fi

# The static half of the site, rendered by the site into the Build Output
# directory, with its routing.
#
# `Web.render` answers a response for a path, so producing every page is that
# many calls: no server is started, no port is taken, and the build makes no
# requests to itself. What is rendered is `Seo.paths`, the list the sitemap is
# built from, so the two cannot disagree about which pages exist.
PUDU_SITE_URL="$PUDU_SITE_URL" PUDU_ASSET_VERSION="$asset_version" \
  PUDU_CATALOG_PATH="$root/website/data/api.json" \
  PUDU_PACKAGES_PATH="$packages_path" \
  PUDU_DOCS_PATH="$root/website/docs" \
  PUDU_BLOG_PATH="$root/website/blog" \
  PUDU_LESSONS_PATH="$root/website/lessons" \
  PUDU_RECORDINGS_PATH="$root/website/data/lessons.json" \
  PUDU_RELEASES_PATH="$root/website/data/releases.json" \
  PUDU_DOCUMENTS_PATH="$root" \
  PUDU_RELEASE_NOTES_PATH="$root/packages/pudu/v0.1/release-notes" \
  PUDU_PLAYGROUND_EXAMPLES="$root/website/playground/examples" \
  PUDU_PLAYGROUND_RUNNER="$playground_runner" \
  PUDU_PLAYGROUND_ISOLATION=confined \
  PUDU_PLAYGROUND_TOKEN="${PUDU_PLAYGROUND_TOKEN:-prerender}" \
  "$compiler" run "$root/website/src/Prerender.pudu" "$output"

# `provided.al2023` runs the artefact directly: the platform starts `bootstrap` and
# speaks to it over the Lambda runtime interface, which `Std.Http.Server.Lambda`
# implements. No Node launcher, and nothing to add helpers to.
printf '%s\n' \
  '{' \
  '  "runtime": "provided.al2023",' \
  '  "handler": "bootstrap",' \
  '  "architecture": "x86_64",' \
  '  "environment": {' \
  "    \"PUDU_SITE_URL\": \"$site_url_json\"," \
  "    \"PUDU_ASSET_VERSION\": \"$asset_version\"," \
  "    \"PUDU_PLAYGROUND_RUNNER\": \"$runner_json\"," \
  '    "PUDU_PACKAGES_PATH": "website/data/packages",' \
  '    "PUDU_SITE_LOG_FORMAT": "json",' \
  '    "PUDU_PLAYGROUND_ISOLATION": "confined",' \
  '    "PUDU_PLAYGROUND_COMPILER": "/var/task/pudu",' \
  '    "PUDU_PLAYGROUND_LIBRARY": "/var/task/lib",' \
  '    "PUDU_PLAYGROUND_SANDBOX": "/var/task/website/playground/sandbox.sh",' \
  '    "PUDU_PLAYGROUND_WORKSPACE": "/tmp"' \
  '  },' \
  '  "maxDuration": 60' \
  '}' > "$function_dir/.vc-config.json"

chmod 644 "$function_dir/.vc-config.json" 2>/dev/null || true

# The routing is written by the prerender itself (`Std.Site`, Vercel target):
# the redirect for the old guide address, cache policies for assets, the
# requests that go to the function before any file, then every rendered page
# by its directory, and the function for whatever no page answers. It is
# derived from the files that were written, so a page added later needs no
# route here.

echo "Built $output"
