#!/bin/bash
# make deps-windows (MSYS2 UCRT64 x64 shell): the LGPL-only FFmpeg shipped with the Windows x64 release.
# MSYS2's FFmpeg is a GPLv3 build (x264, x265, xvid, ...); this build contains only the codecs and containers used
# by the game's movies. SDL3 and the compiler runtime DLLs still come from MSYS2.
# Needs the packages from tools/setup_windows.ps1 (clang, make, nasm, curl). Delete build/deps-win to rebuild.
# FFmpeg is configured for a neutral prefix and installed with DESTDIR so no path of this machine ships.
set -euo pipefail
cd "$(dirname "$0")/.."

MSYS_ARCH="${MSYSTEM_CARCH:-$(uname -m)}"
if [[ "${MSYSTEM:-}" != UCRT64 || "$MSYS_ARCH" != x86_64 ]]; then
    echo "Run make deps-windows from the MSYS2 UCRT64 x86_64 shell." >&2
    exit 1
fi
for tool in clang clang++ make nasm curl nproc; do
    command -v "$tool" >/dev/null 2>&1 || { echo "Missing '$tool'. Run tools/setup_windows.ps1 first." >&2; exit 1; }
done

P=$PWD/build/deps-win
S=$P/src
mkdir -p "$S"
JOBS=$(nproc)
NEUTRAL=/opt/las-recomp-deps

fetch() {  # url sha256 file
    [ -f "$S/$3" ] || curl -fsSL -o "$S/$3.part" "$1" && { [ -f "$S/$3" ] || mv "$S/$3.part" "$S/$3"; }
    echo "$2  $S/$3" | sha256sum -c --quiet
}
unpack() { rm -rf "$S/$2" && mkdir -p "$S/$2" && tar -xf "$S/$1" -C "$S/$2" --strip-components 1; }

fetch https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz \
      8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e ffmpeg-9.0.2.tar.xz

if [ ! -f "$P/lib/libavcodec.dll.a" ]; then
    unpack ffmpeg-9.0.2.tar.xz ffmpeg
    (cd "$S/ffmpeg" && ./configure --prefix="$NEUTRAL" --cc=clang --cxx=clang++ --arch=x86_64 --target-os=mingw32 \
        --enable-shared --disable-static \
        --disable-autodetect --disable-programs --disable-doc --disable-network --disable-avdevice --disable-avfilter \
        --disable-swresample --disable-everything \
        --enable-protocol=file --enable-demuxer=matroska,mov \
        --enable-decoder=vp9,vp8,vorbis,opus,h264,aac --enable-parser=vp9,vp8,vorbis,opus,h264,aac \
        && make -j"$JOBS" && rm -rf "$S/ffmpeg-root" && make install DESTDIR="$S/ffmpeg-root")
    cp -R "$S/ffmpeg-root$NEUTRAL"/. "$P"/
    sed -i "s|$NEUTRAL|$P|g" "$P"/lib/pkgconfig/lib{avformat,avcodec,avutil,swscale}.pc
fi
if [ "${CI:-}" != true ]; then
    for f in "$P"/bin/*.dll; do
        ! grep -qaiF -e "$PWD" -e "$(cygpath -m "$PWD")" -e "$(cygpath -w "$PWD")" "$f" || { echo "$f holds a path of this machine"; exit 1; }
    done
fi
grep -qa 'GPL version 3\|--enable-gpl' "$P"/bin/avcodec-*.dll && { echo "deps-win: FFmpeg is not LGPL"; exit 1; }
echo "deps-win: $(ls "$P/bin"/*.dll | xargs -n1 basename | tr '\n' ' ')"
