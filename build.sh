#!/bin/sh
# Builds libSDL2.a and libSDL2_test.a from the patched tree, inside the
# walkero/amigagccondocker:os4-gcc15 image:
#
#   docker run --rm -v <this repo>:/src -v <Mesa SDK>:/sdk:ro \
#       walkero/amigagccondocker:os4-gcc15 sh /src/build.sh [options]
#
# <Mesa SDK> is the SDK from Mesa for AmigaOS 4 (the directory holding
# include/include_h/interfaces/vulkan.h and local/common/include/Mesa).
# DEBUG=1 adds SDL's debug output (-DDEBUG); other arguments go to make,
# e.g. VULKAN=0.
# Results land in build/out.
set -eu

debug=
for a do
    shift
    case $a in
        DEBUG=1) debug=-DDEBUG ;;
        DEBUG=*) ;;
        *) set -- "$@" "$a" ;;
    esac
done

src=/src
sdk=/sdk
work=/tmp/SDL
out=$src/build/out

[ -d "$src/build/SDL" ] || { echo "Run ./apply-patches.sh first." >&2; exit 1; }
[ -f "$sdk/include/include_h/interfaces/vulkan.h" ] || echo "warning: $sdk has no interfaces/vulkan.h; only VULKAN=0 will build" >&2

# The bind mount is slow to compile from; build in a copy.
rm -rf "$work"
cp -a "$src/build/SDL" "$work"
mkdir -p "$out"
cd "$work"

# OGLES2's library interface headers exist only under clib4 in the image;
# they don't depend on the C library.
S=/opt/ppc-amigaos/ppc-amigaos/SDK
C4=$S/local/clib4/include
mkdir -p /tmp/inc/proto /tmp/inc/inline4 /tmp/inc/interfaces /tmp/inc/ogles2
cp "$C4/proto/ogles2.h" /tmp/inc/proto/
cp "$C4/inline4/ogles2.h" /tmp/inc/inline4/
cp "$C4/interfaces/ogles2.h" /tmp/inc/interfaces/
cp -r "$C4/ogles2/." /tmp/inc/ogles2/

COMMON="$debug -I/tmp/inc -I/tmp/inc/ogles2 -Wno-error=array-bounds"
# The file that sees interfaces/mesa.h needs Mesa's GL headers; every other
# file needs MiniGL's. The Vulkan SDK reaches only SDL_os4vulkanlib.c, through
# the Makefile's VULKAN_SDK.
MESA_CC="ppc-amigaos-gcc $COMMON -I$sdk/include/include_h -I$sdk/local/common/include/Mesa -I$sdk/local/common/include"
MGL_CC="ppc-amigaos-gcc $COMMON -I$S/local/common/include/MiniGL"
MK="make -f Makefile.amigaos4 VULKAN_SDK=$sdk"

$MK CC="$MESA_CC" "$@" src/video/amigaos4/SDL_os4mesa.o > "$out/build.log" 2>&1 ||
    { tail -30 "$out/build.log"; exit 1; }
$MK -j"$(nproc)" CC="$MGL_CC" "$@" libSDL2.a libSDL2_test.a >> "$out/build.log" 2>&1 ||
    { grep -E 'error' "$out/build.log" | head -30; exit 1; }

cp libSDL2.a libSDL2_test.a "$out/"
echo "Built $out/libSDL2.a and $out/libSDL2_test.a (log: $out/build.log)"
