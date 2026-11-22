#!/usr/bin/env bash
# Build HarfBuzz for Odin's own WASM target (js_wasm32) -- NO Emscripten.
# Output (git-ignored; the bindings' JS branch imports them):
#   libs/harfbuzz_wasm.o  the library, ONE merged object
#   libs/harfbuzz_empty.o an empty object
# Why two: stock Odin passes every `foreign import` of a wasm .o to the linker separately, and a
# non-.o path becomes a JS import module instead of a link input. The bindings import the library
# from 19 files x 3 names, so exactly ONE import (hb_link.odin, @(require)) names the real object
# and all the others name the empty one: their foreign procs still resolve as plain C symbols.
#
# HarfBuzz is C++ (no exceptions/RTTI) but needs a few C++ standard headers (type_traits,
# utility, functional, ...). We use libc++'s HEADERS only (nothing from libc++ is linked) with a
# freestanding __config_site and small C-header fixes, see ../wasm-support/include-cxx{,-c}.
# libc functions libc-shim lacks come from wasm-support/libc_extras.o, linked ONCE by
# src/web/webc (not embedded here: two libraries embedding it would clash). The library itself
# is merged into ONE object with `wasm-ld -r`.
#
# Built: the core library (harfbuzz.cc: shaping, OpenType layout, AAT) without FreeType glue,
# without file loading (HB_NO_OPEN: fonts come from memory) and without subsetting.
#
#   CLANG=... / WASM_LD=... / LIBCXX_INCLUDE=...(libc++ headers dir)  override tool locations
#   HB_SRC_CACHE=dir  where the tarball is kept (default: <repo>/artifacts/wasm-src)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
HERE="$PWD"
SUPPORT="$HERE/../wasm-support"
source "$SUPPORT/toolchain.sh"

HB_VERSION="10.1.0"   # the version the bindings in harfbuzz/ were written for
HB_SHA256="6ce3520f2d089a33cef0fc48321334b8e0b72141f6a763719aaaecd2779ecb82"
HB_URL="https://github.com/harfbuzz/harfbuzz/releases/download/${HB_VERSION}/harfbuzz-${HB_VERSION}.tar.xz"
CACHE="${HB_SRC_CACHE:-$HERE/../../artifacts/wasm-src}"

CLANG="$(find_clang)"; WASM_LD="$(find_wasm_ld)"
CLANGXX=("$CLANG" --driver-mode=g++)
LIBCXX="$(find_libcxx "$CLANG")"
SYSROOT="$(libc_shim)"

mkdir -p "$CACHE"
TARBALL="$CACHE/harfbuzz-${HB_VERSION}.tar.xz"
if [ ! -f "$TARBALL" ]; then
    echo "downloading HarfBuzz ${HB_VERSION}"
    # The release asset comes from GitHub, which throttles: a transient error here failed a CI job with curl's exit 22. Retry,
    # and keep the incomplete file out of the cache under a .part name.
    curl -sfL --retry 5 --retry-delay 2 --retry-all-errors --max-time 600 "$HB_URL" -o "$TARBALL.part" \
      && mv "$TARBALL.part" "$TARBALL" \
      || { rm -f "$TARBALL.part"; echo "ERROR: could not download HarfBuzz ${HB_VERSION} from ${HB_URL}"; exit 1; }
fi
GOT="$(sha256_of "$TARBALL")"
[ "$GOT" = "$HB_SHA256" ] || { echo "ERROR: HarfBuzz tarball SHA-256 mismatch ($GOT)"; rm -f "$TARBALL"; exit 1; }
SRC="$CACHE/harfbuzz-${HB_VERSION}"
[ -d "$SRC" ] || tar -xf "$TARBALL" -C "$CACHE"

OBJ="$(mktemp -d)"; trap 'rm -rf "$OBJ"' EXIT
# Include order matters: libc++ must see its own C-header wrappers before the C library, and the
# fixes in include-cxx-c sit between libc++ and libc-shim.
"${CLANGXX[@]}" -c -O2 --target=wasm32 --sysroot="$SYSROOT" -nostdinc++ \
    -isystem "$SUPPORT/$(libcxx_config_dir "$LIBCXX")" -isystem "$LIBCXX" -isystem "$SUPPORT/include-cxx-c" \
    -isystem "$SYSROOT/include" \
    -std=c++17 -Dtypeof=__typeof__ -fno-exceptions -fno-rtti -fno-threadsafe-statics -include stdint.h \
    -DHB_NO_MT -DHB_NO_ATEXIT -DHB_NO_OPEN -DNDEBUG -Wno-everything -Wno-error -Wno-writable-strings \
    "$SRC/src/harfbuzz.cc" -o "$OBJ/harfbuzz.o"

mkdir -p libs
"$WASM_LD" -r "$OBJ"/*.o -o "$HERE/libs/harfbuzz_wasm.o"
echo "" | "$CLANG" -c -x c --target=wasm32 - -o "$HERE/libs/harfbuzz_empty.o"
echo "built $HERE/libs/harfbuzz_wasm.o ($(wc -c < "$HERE/libs/harfbuzz_wasm.o") bytes) + harfbuzz_empty.o"
