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
# libc functions libc-shim lacks come from ../wasm-support/libc_extras.c. Everything is merged
# into ONE object with `wasm-ld -r`.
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

HB_VERSION="10.1.0"   # the version the bindings in harfbuzz/ were written for
HB_SHA256="6ce3520f2d089a33cef0fc48321334b8e0b72141f6a763719aaaecd2779ecb82"
HB_URL="https://github.com/harfbuzz/harfbuzz/releases/download/${HB_VERSION}/harfbuzz-${HB_VERSION}.tar.xz"
CACHE="${HB_SRC_CACHE:-$HERE/../../artifacts/wasm-src}"

find_clang() {
    if [ -n "${CLANG:-}" ]; then echo "$CLANG"; return; fi
    for c in /opt/homebrew/opt/llvm/bin/clang /usr/local/opt/llvm/bin/clang \
             "$(command -v clang-22 clang-21 clang-20 clang 2>/dev/null | head -1)"; do
        if [ -n "$c" ] && [ -x "$c" ] && "$c" --print-targets 2>/dev/null | grep -qi wasm32; then echo "$c"; return; fi
    done
    echo "ERROR: no clang with the wasm32 backend (Apple's has none; 'brew install llvm')" >&2; exit 1
}
find_wasm_ld() {
    if [ -n "${WASM_LD:-}" ]; then echo "$WASM_LD"; return; fi
    command -v wasm-ld || ls /opt/homebrew/bin/wasm-ld /usr/local/bin/wasm-ld 2>/dev/null | head -1 \
        || { echo "ERROR: wasm-ld not found ('brew install lld')" >&2; exit 1; }
}
CLANG="$(find_clang)"; WASM_LD="$(find_wasm_ld)"
CLANGXX="${CLANG%clang}clang++"; [ -x "$CLANGXX" ] || CLANGXX="$CLANG --driver-mode=g++"
LIBCXX="${LIBCXX_INCLUDE:-$(dirname "$(dirname "$CLANG")")/include/c++/v1}"
[ -d "$LIBCXX" ] || { echo "ERROR: libc++ headers not found at $LIBCXX (set LIBCXX_INCLUDE)"; exit 1; }
SYSROOT="$(odin root)vendor/libc-shim"
[ -d "$SYSROOT" ] || { echo "ERROR: $SYSROOT missing (needs an Odin with vendor:libc-shim)"; exit 1; }

mkdir -p "$CACHE"
TARBALL="$CACHE/harfbuzz-${HB_VERSION}.tar.xz"
[ -f "$TARBALL" ] || { echo "downloading HarfBuzz ${HB_VERSION}"; curl -sfL "$HB_URL" -o "$TARBALL"; }
GOT="$(shasum -a 256 "$TARBALL" | awk '{print $1}')"
[ "$GOT" = "$HB_SHA256" ] || { echo "ERROR: HarfBuzz tarball SHA-256 mismatch ($GOT)"; rm -f "$TARBALL"; exit 1; }
SRC="$CACHE/harfbuzz-${HB_VERSION}"
[ -d "$SRC" ] || tar -xf "$TARBALL" -C "$CACHE"

OBJ="$(mktemp -d)"; trap 'rm -rf "$OBJ"' EXIT
# Include order matters: libc++ must see its own C-header wrappers before the C library, and the
# fixes in include-cxx-c sit between libc++ and libc-shim.
"$CLANGXX" -c -O2 --target=wasm32 --sysroot="$SYSROOT" -nostdinc++ \
    -isystem "$SUPPORT/include-cxx" -isystem "$LIBCXX" -isystem "$SUPPORT/include-cxx-c" \
    -isystem "$SYSROOT/include" \
    -std=c++17 -Dtypeof=__typeof__ -fno-exceptions -fno-rtti -fno-threadsafe-statics -include stdint.h \
    -DHB_NO_MT -DHB_NO_ATEXIT -DHB_NO_OPEN -DNDEBUG -Wno-everything -Wno-error -Wno-writable-strings \
    "$SRC/src/harfbuzz.cc" -o "$OBJ/harfbuzz.o"
"$CLANG" -c -O2 --target=wasm32 --sysroot="$SYSROOT" "$SUPPORT/libc_extras.c" -o "$OBJ/libc_extras.o"

mkdir -p libs
"$WASM_LD" -r "$OBJ"/*.o -o "$HERE/libs/harfbuzz_wasm.o"
echo "" | "$CLANG" -c -x c --target=wasm32 - -o "$HERE/libs/harfbuzz_empty.o"
echo "built $HERE/libs/harfbuzz_wasm.o ($(wc -c < "$HERE/libs/harfbuzz_wasm.o") bytes) + harfbuzz_empty.o"
