#!/bin/bash
# Fetch the pinned Zig compiler used by the start screen to build game code on the player's machine.
# The published Windows build carries the x86_64-windows compiler only.
set -euo pipefail
cd "$(dirname "$0")/.."
VER=0.17.0
case "$(uname -s)" in Darwin) OS=macos;; Linux) OS=linux;; *) OS=windows;; esac

if [ "$OS" = windows ]; then
    MSYS_ARCH="${MSYSTEM_CARCH:-$(uname -m)}"
    if [[ "${MSYSTEM:-}" != UCRT64 || "$MSYS_ARCH" != x86_64 ]]; then
        echo "Run tools/fetch_zig.sh from the MSYS2 UCRT64 x86_64 shell." >&2
        exit 1
    fi
    case "${MSYSTEM_CARCH:-$(uname -m)}" in
        x86_64|AMD64) ARCH=x86_64 ;;
        *) echo "This fork's Windows build supports x86_64 only (MSYS2 UCRT64)." >&2; exit 1 ;;
    esac
    TARGET=${ZIG_TARGET:-x86_64-windows}
    [ "$TARGET" = x86_64-windows ] || { echo "Unsupported Windows Zig target '$TARGET'; expected x86_64-windows." >&2; exit 1; }
else
    case "${MSYSTEM_CARCH:-$(uname -m)}" in arm64|aarch64) ARCH=aarch64;; *) ARCH=x86_64;; esac
    TARGET=${ZIG_TARGET:-$ARCH-$OS}
fi
EXT=tar.xz; [ "${TARGET#*-}" = windows ] && EXT=zip
NAME=zig-$TARGET-$VER
case "$TARGET" in
    aarch64-macos)  SHA=b607e9b9234790a008116ae5bdb71c6243b84b9fb42a53a9e70fde41c06c536a ;;
    x86_64-linux)   SHA=1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026 ;;
    aarch64-linux)  SHA=9e8d11661d4ae3bd57702a3832781e23ad151dde5798e16a5ccd503f65234ff8 ;;
    x86_64-windows) SHA=b5663f69581dcf391293fbf16c06cb80d81d806545ce618b4d0bab7f0eb8c428 ;;
    *) echo "no zig for $TARGET"; exit 1;;
esac
[ -n "$SHA" ] || { echo "tools/fetch_zig.sh: pin the sha256 of $NAME.$EXT first"; exit 1; }

DL=build/zig-dl
mkdir -p "$DL"
if [ ! -f "$DL/$NAME.$EXT" ]; then
    curl -fL --proto '=https' -o "$DL/$NAME.$EXT.part" "https://ziglang.org/download/$VER/$NAME.$EXT"
    mv "$DL/$NAME.$EXT.part" "$DL/$NAME.$EXT"
fi
GOT=$( (shasum -a 256 2>/dev/null || sha256sum) < "$DL/$NAME.$EXT" | cut -d' ' -f1)
[ "$GOT" = "$SHA" ] || { echo "$NAME.$EXT: sha256 $GOT, expected $SHA"; exit 1; }
rm -rf "$DL/$NAME" build/zig
if [ "$EXT" = zip ]; then unzip -q "$DL/$NAME.$EXT" -d "$DL"; else tar -xJf "$DL/$NAME.$EXT" -C "$DL"; fi
mv "$DL/$NAME" build/zig

L=build/zig/lib
case "${TARGET#*-}" in
    macos)   inc='darwin'; src='darwin' ;;
    linux)   inc='linux|glibc'; src='glibc' ;;
    windows) inc='windows|mingw'; src='mingw' ;;
esac
for d in "$L"/libc/include/*; do basename "$d" | grep -qE "$inc" || rm -rf "$d"; done
for d in "$L"/libc/*; do n=$(basename "$d"); [ "$n" = include ] || echo "$n" | grep -qE "^($src)$" || rm -rf "$d"; done
rm -rf "$L/libcxx" "$L/libcxxabi" "$L/libtsan" "$L/docs" build/zig/doc
echo "build/zig: zig $VER for $TARGET, $(du -sh build/zig | cut -f1)"
