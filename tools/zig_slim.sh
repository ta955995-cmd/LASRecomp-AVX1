#!/bin/bash
# usage: tools/zig_slim.sh <game code flags>: create the small Windows x64 Zig compiler shipped with the release.
# Its runtime libraries are compiled ahead of time, so players do not build the MinGW runtime on first launch.
set -euo pipefail
cd "$(dirname "$0")/.."
MSYS_ARCH="${MSYSTEM_CARCH:-$(uname -m)}"
if [[ "${MSYSTEM:-}" != UCRT64 || "$MSYS_ARCH" != x86_64 ]]; then
    echo "Run tools/zig_slim.sh from the MSYS2 UCRT64 x86_64 shell." >&2
    exit 1
fi
Z=build/zig O=build/zig-slim W=build/zig-slim-work OA=$PWD/build/zig-slim
[ -x "$Z/zig.exe" ] || { echo "tools/fetch_zig.sh first (the compiler)"; exit 1; }
rm -rf "$O" "$W"
mkdir -p "$W/cache" "$O/lib/std" "$O/rt"
export ZIG_GLOBAL_CACHE_DIR="$(cygpath -w "$PWD/$W/cache")" ZIG_LOCAL_CACHE_DIR="$(cygpath -w "$PWD/$W/cache")"
mkdir -p "$W/tmp"
export TMPDIR="$(cygpath -w "$PWD/$W/tmp")" TMP="$(cygpath -w "$PWD/$W/tmp")" TEMP="$(cygpath -w "$PWD/$W/tmp")"
flags=()
for f in "$@"; do
    case $f in -march=*) c=${f#-march=}; flags+=("-mcpu=${c//-/_}") ;; *) flags+=("$f") ;; esac
done

printf '#include "cpu.h"\n#include "simd.h"\n' > "$W/probe.c"
"$Z/zig.exe" cc "${flags[@]}" -Iruntime -c "$W/probe.c" -o "$W/probe.o" -MD -MF "$W/probe.d"
"$Z/zig.exe" cc "${flags[@]}" -Iruntime '-DGAMELIB_ID="0"' -c tools/gamelib_entry.c -o "$W/entry.o" -MD -MF "$W/entry.d"
cp -R "$Z/lib/include" "$O/lib/"
n=$(find "$O/lib/include" -type f | wc -l)
for h in $(cat "$W/probe.d" "$W/entry.d" | tr ' ' '\n' | tr -d '\r' | sed -n 's|^build/zig/lib/|lib/|p' | sort -u); do
    [ -f "$O/$h" ] && continue
    mkdir -p "$O/$(dirname "$h")"
    cp "$Z/$h" "$O/$h"
    n=$((n + 1))
done
cp "$Z/zig.exe" "$Z/LICENSE" "$O/"
cp "$Z/lib/std/std.zig" "$O/lib/std/"

printf 'LIBRARY lasrecomp.exe\nEXPORTS\nprobe_host\n' > "$W/host.def"
printf 'void probe_host(void);\n__declspec(dllexport) void probe(void) { probe_host(); }\n' > "$W/dll.c"
ZA=$PWD/$Z/zig.exe
(cd "$W" && "$ZA" dlltool -d host.def -l host.a -m i386:x86-64 && "$ZA" cc "${flags[@]}" -c dll.c -o dll.o &&
    "$ZA" cc -shared -s -o probe.dll dll.o host.a -v 2> link.log) || { echo "tools/zig_slim.sh: probe link failed ($W/link.log)"; exit 1; }
line=$(grep '^lld-link ' "$W/link.log" | tail -1 | tr -d '\r')
[ -n "$line" ] || { echo "tools/zig_slim.sh: no lld-link line in $W/link.log"; exit 1; }
: > "$O/rt/link.rsp"
for t in $line; do
    case $t in
        lld-link) ;;
        -OUT:*|-PDB:*|-PDBALTPATH:*|-DEBUG|-IMPLIB:*) ;;
        -*) echo "$t" >> "$O/rt/link.rsp" ;;
        *ubsan_rt*) ;;
        *.lib|*.obj)
            if [[ $t == *cache* ]]; then
                p=$(cygpath -u "$t"); [[ $p == /* ]] || p=$W/$p
                cp "$p" "$O/rt/"
                basename "$p" >> "$O/rt/link.rsp"
            fi ;;
    esac
done
echo "-NOIMPLIB" >> "$O/rt/link.rsp"

rm -rf "$W/cache2"
export ZIG_GLOBAL_CACHE_DIR="$(cygpath -w "$PWD/$W/cache2")" ZIG_LOCAL_CACHE_DIR="$(cygpath -w "$PWD/$W/cache2")"
"$O/zig.exe" cc "${flags[@]}" -Iruntime -c "$W/probe.c" -o "$W/probe2.o"
"$O/zig.exe" cc "${flags[@]}" -Iruntime '-DGAMELIB_ID="0"' -c tools/gamelib_entry.c -o "$W/entry2.o"
(cd "$W" && "$OA/zig.exe" lld-link "@$(cygpath -w "$OA/rt/link.rsp")" "-LIBPATH:$(cygpath -w "$OA/rt")" \
    -OUT:probe2.dll dll.o host.a) || { echo "tools/zig_slim.sh: the slim zig's link failed"; exit 1; }
built=$(find "$W/cache2" -name '*.lib' | wc -l)
[ "$built" = 0 ] || { echo "tools/zig_slim.sh: the slim zig still built $built libraries"; exit 1; }
echo "build/zig-slim: $n headers, $(ls "$O/rt" | wc -l) runtime files, $(find "$O" -type f | wc -l) files, $(du -sh "$O" | cut -f1)"
