# SDL2-Vulkan

Vulkan support for the AmigaOS 4 port of [SDL 2](https://www.libsdl.org/).

This repository does not carry a copy of SDL. It pins the AmigaOS 4 port,
[AmigaPorts/SDL](https://github.com/AmigaPorts/SDL) (`SDL2` branch), as a git
submodule, and holds the AmigaOS 4 changes as a series of patches applied on
top of it at build time.

> **Status: pre-release.** The Vulkan driver stack these patches target
> (`vulkan.library` and RADV from Mesa for AmigaOS 4) has not been publicly
> released yet. Until it is, the Vulkan parts can be built but not used
> outside development setups.

## AI assistance

The changes in `patches/` were written with the help of an AI assistant
(Claude, by Anthropic), working under the direction of the repository owner,
for the AmigaOS 4-specific Vulkan stack. Each patch carries a
`Co-Authored-By: Claude` trailer. SDL's own contribution policy does not
accept AI-generated code, so these changes are kept here rather than
submitted upstream.

## What it adds

- **Vulkan surfaces** (`SDL_WINDOW_VULKAN`, `SDL_Vulkan_*`) through
  `vulkan.library` and the `VK_AMIGA_surface` extension.
  `SDL_Vulkan_GetInstanceExtensions()` returns `VK_KHR_surface` and
  `VK_AMIGA_surface`.
- **Window re-creation:** changing fullscreen mode, or the resizable or
  bordered state, closes the Intuition window and opens a new one. The
  window's Vulkan surfaces move to the new window, and the swapchain reports
  `VK_ERROR_OUT_OF_DATE_KHR` so the application recreates it, as after a
  resize.
- **Static Vulkan SDK programs:** a program linked with the Vulkan SDK's
  `libvulkan.a` gets its own `vkGetInstanceProcAddr` back from
  `SDL_Vulkan_GetVkGetInstanceProcAddr()`, so the program and SDL agree on the
  pointer (FFmpeg's Vulkan code checks this).
- Fixes found along the way: windows kept within their screen, screen mode
  refresh rates, and threads still running at the program's end named on the
  debug output in every build (such a thread crashes once the program is
  unloaded).

`vulkan.library` is opened only when an application asks for Vulkan, so a
program that doesn't use Vulkan runs as before, with or without the library
installed.

## Requirements

**To run:**

- AmigaOS 4.1 Final Edition.
- `vulkan.library` **1.4 or later** from Mesa for AmigaOS 4. The library's
  version is the Vulkan API version it provides. Older versions, and other
  libraries of the same name with a different interface, are refused.

**To build:**

- Docker with the `walkero/amigagccondocker:os4-gcc15` image (adtools GCC 15,
  newlib).
- The Vulkan SDK for AmigaOS 4 (`interfaces/vulkan.h`). The image's SDK
  already carries the GL headers.

## Building

```sh
git clone --recurse-submodules https://github.com/derfsss/SDL2-Vulkan.git
cd SDL2-Vulkan
./apply-patches.sh                     # creates build/SDL
docker run --rm -v "$PWD":/src -v <Vulkan SDK>:/sdk:ro \
    walkero/amigagccondocker:os4-gcc15 sh /src/build.sh
```

`libSDL2.a` and `libSDL2_test.a` are written to `build/out/`, with the full
log in `build/out/build.log`. Arguments to `build.sh`:

| Option | Effect |
| --- | --- |
| `VULKAN=0` | Build without Vulkan |
| `DEBUG=1` | SDL debug output (`dprintf`, built with `-DDEBUG`) |

Vulkan is built by default. After changing `VULKAN`, start again from
`./apply-patches.sh` (or run `make clean` in the build tree). Only
`SDL_os4vulkanlib.c` is compiled against the Vulkan SDK
(`VULKAN_SDK`), because the SDK also carries GL headers that would
shadow MiniGL's.

`build/SDL` is an ordinary git repository: the submodule's tree is its first
commit and each patch a commit on top, so `git log` and `git diff` there show
exactly what the patches change.

## Using it

Applications use SDL 2's normal Vulkan API. Points specific to AmigaOS 4:

- SDL 2 has no `SDL_Vulkan_DestroySurface()`, so it can't tell when an
  application destroys a surface. If `vulkan.library` has no
  `vkUpdateAmigaSurfaceAMIGA`, fullscreen, resizable and bordered changes are
  therefore refused for any window that has had a Vulkan surface.

More detail is in `docs/README-amigaos4.md` in the patched tree.

## The patches

| Patch | Change |
| --- | --- |
| 0001 | Vulkan support in the AmigaOS 4 video driver (opt-in) |
| 0002 | Keep windows within their screen |
| 0003 | Report screen mode refresh rates |
| 0004 | Build Vulkan by default in this repository |
| 0005 | Name threads left running at the program's end |
| 0006 | Unload a Vulkan loader the program left loaded at video quit |
| 0007 | Let a window's last change land before it closes |

Patch 0001 leaves Vulkan off unless `VULKAN=1` is given, as an upstream
change would; 0004 turns it on for this repository.

## Updating to a newer AmigaPorts/SDL

```sh
git -C SDL fetch origin
git -C SDL checkout origin/SDL2
./apply-patches.sh                     # fix any patch that no longer applies
# after fixing, in build/SDL: git am --continue, then
git -C build/SDL format-patch -o ../../patches HEAD~7    # 7 = number of patches
git add SDL patches
git commit -m "Update to AmigaPorts/SDL <commit>"
```

A patch that still applies may already be upstream in another form: check each
one against the new base's history before keeping it. (The thread start race
fix was dropped for this reason: AmigaPorts/SDL `1717f3f685` fixes it, and
applied on top it took the thread list's lock twice.)

Check the build with and without `VULKAN=0` before committing.

## Related

- [SDL3-Vulkan](https://github.com/derfsss/SDL3-Vulkan): the same Vulkan
  support for SDL 3, plus the SDL GPU API and the `gpu` renderer.
- [AmigaPorts/SDL](https://github.com/AmigaPorts/SDL): the AmigaOS 4 port of
  SDL these patches apply to.

## Licence

SDL, and these patches to it, are distributed under the zlib licence; see
[LICENSE.txt](LICENSE.txt).
