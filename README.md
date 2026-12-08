# Flycastrophe

Flycastrophe is a Sega Dreamcast, Naomi and Atomiswave emulator for low-power ARM handhelds. It's
[Flycast](https://github.com/flyinghead/flycast)'s libretro core with the speed changes from
[Deadcast](https://github.com/tyrannotorus/emulator-dreamcast-deadcast) ported in, plus a few of
its own. The name is a warning: it trades some accuracy for speed, so a game that looks wrong here
may be fine in Flycast.

It's a regular libretro core, so any frontend that gives it an OpenGL ES 3 context can run it. It's
developed and measured on the Miniloong Pocket 1.

## Getting it

- **Leaf (Miniloong Pocket 1):** install **Flycastrophe** from Pak Rat, or download it from the
  [Flycastrophe-pak releases](https://github.com/Helaas/Flycastrophe-pak/releases).
  [Flycastrophe-pak](https://github.com/Helaas/Flycastrophe-pak) is the Leaf package: it builds
  the core from a pinned commit of this repository with a trained compiler profile, and its
  releases hold the binaries.
- **Other custom firmware:** some include Flycastrophe already, with builds of their own. Look for
  it in your firmware's list of Dreamcast cores.
- **Anything else:** [build it](#building). This repository holds the source and has no binary
  releases.

## How fast it is

The Miniloong Pocket 1 has an RK3566 (four Cortex-A55 cores at 2 GHz, Mali-G52). These scenes ran
there in RetroArch from the same savestates, without a frame limit:

| Scene | Flycast | Flycastrophe |
| --- | ---: | ---: |
| Crazy Taxi | 58 fps | **99 fps** |
| Sonic Adventure 2 | 61 fps | **126 fps** |

Flycast here is its own libretro core as Leaf ships it, measured on 2026-11-10. Flycastrophe is the
profile-guided build of `74e60f16`, measured on 2026-11-30. Both games run at 60 fps in play, so the
extra is headroom for heavier scenes. Windows CE games, the hardest on the emulated CPU, have
headroom too: Sega Rally 2's race reaches 170% of full speed and Armada 174%.

Other devices differ: a slower CPU, or a build without the profile, gives lower numbers. The
measurements behind each change are in [flycastrophe/evidence](flycastrophe/evidence/).

## What's in it

- The sound chip (AICA) runs on a thread of its own, and so does the preparation of each frame's
  polygons.
- Deadcast's recompiler for the SH4: the whole memory map in one window, pinned registers, faster
  vector math and idle-loop skipping. Windows CE games get the same treatment.
- A code cache on disk: the code a game ran is compiled again right after a state load, so it
  doesn't stall during the first seconds.
- A smaller vertex format, and textures that aren't uploaded again when their data hasn't changed.
- Fewer and cheaper draws: each draw says which vertices it uses, runs of small shadow volumes are a
  single draw, and see-through polygons that share no pixel are drawn together.
- Fewer GL calls each frame, part of it from FlyCast Fast UMRK.
- Fast Depth, an option that's off by default: the graphics chip drops hidden pixels before it colors
  them, a third to half of its work per frame. The idea comes from
  [nodosumi](https://github.com/cloudwithax/nodosumi).
- Deadcast's translucent-sorting fixes.
- Frame skipping when a game falls behind, so it keeps full speed and clean sound.

Left out: Deadcast's Vulkan renderer work (Flycastrophe renders with OpenGL ES, which measured faster
on the Miniloong Pocket 1), and everything specific to Deadcast's own program and to the TrimUI
Brick. [FLYCASTROPHE.md](FLYCASTROPHE.md) lists every change, what was left out, and why.

## Options

If a game looks, sounds or plays wrong, try turning off the option that fits. The options that are on
by default:

| Option | What it does |
| --- | --- |
| Threaded Audio | Runs the sound chip on its own thread. Turn it off if a game's sound or timing goes wrong. |
| Parse Thread | Prepares each frame's polygons on its own thread. Helps games limited by drawing, costs a little in the rest. |
| Fast Vector Math | Computes the CPU's vector instructions faster but less exactly. Turn it off if a game's geometry jitters. |
| Idle Loop Skip | Skips the wait loops of the games Flycastrophe knows. Turn it off if a game hangs or runs at the wrong speed. |
| Group Translucent Polygons | Draws see-through polygons that share no pixel together. Every pixel still gets its polygons in the game's order, so the picture is the same. |
| Auto Skip Frame | Set to Maximum: skips up to two frames in a row while a game is behind. |

The first four take effect the next time you start the game.

**Fast Depth** is off by default. Turn it on if you raise the internal resolution: at 960x720, the
Miniloong Pocket 1's own resolution, Crazy Taxi goes from 75% of full speed to full speed with it. At
640x480 it doesn't add frames, but the graphics chip has a third to half less to do. A few pixels on polygon edges can come out different. It needs a graphics driver with a float depth
buffer and clip control and does nothing without one, isn't used for Naomi 2 games or with Native
Depth Interpolation, and takes effect the next time you start the game.

Audio DSP and anisotropic filtering are off by default, as in Deadcast. Turn Audio DSP on if a game's
sound lacks its reverb. Transparency sorting defaults to per-strip, and per-pixel sorting isn't
available.

## Building

Flycastrophe is Flycast's libretro build with one extra switch. Get the submodules the OpenGL ES
build needs:

```
git submodule update --init --depth 1 core/deps/asio core/deps/libchdr core/deps/rcheevos core/deps/tinygettext
git -C core/deps/tinygettext submodule update --init --recursive --depth 1
```

Then build:

```
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DLIBRETRO=ON -DFLYCASTROPHE=ON \
      -DUSE_GLES=ON -DUSE_VULKAN=OFF -DUSE_OPENMP=OFF -DUSE_HOST_LIBZIP=OFF \
      -DCMAKE_POSITION_INDEPENDENT_CODE=TRUE -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON
cmake --build build --target flycast_libretro
```

The recompiler work is for 64-bit ARM. That's the only build this repository's CI makes, with the
Miniloong Pocket 1's toolchain.

## Adding it to a firmware

What `FLYCASTROPHE=ON` changes next to Flycast, so the two can be installed side by side:

- **Names:** the file is `flycastrophe_libretro.so` and the library reports itself as "Flycastrophe",
  so a frontend keeps its settings apart from Flycast's. The core options keep Flycast's
  `reicast_` prefix, and Flycastrophe's own start with `reicast_fcr_`.
- **VMUs:** shared VMUs are in `<system>/dc/flycastrophe/`, so a save never lands in a VMU another
  Flycast core is using. BIOS files stay in `<system>/dc/`, as with Flycast.
- **Code cache:** a `<content>.blocks` file per game in the frontend's save directory, written when
  the game is closed. Deleting it is safe, and a core that can't use it replaces it.
- **Defaults:** the speed options are on. The per-pixel (GL4) renderer is left out.
- **Info file:** Flycastrophe-pak has a
  [`flycastrophe_libretro.info`](https://github.com/Helaas/Flycastrophe-pak/blob/main/info/flycastrophe_libretro.info)
  you can start from.

To see what limits a game on your device, set `FLYCASTROPHE_PERF=1` in the environment: the core logs
a line every second with its emulated speed, thread loads and frame skips.

Two build choices that help: link-time optimization, as above, and turning the compiler's stack
protector off if your toolchain enables it (`-fno-stack-protector`, up to about 2% here).
[Flycastrophe-pak](https://github.com/Helaas/Flycastrophe-pak/blob/main/core/pgo/README.md) explains
how its profile is trained. A profile only fits the commit it was trained on.

## This repository

- [FLYCASTROPHE.md](FLYCASTROPHE.md): the port ledger, every Deadcast change and its outcome, and
  the ideas taken from nodosumi.
- [flycastrophe/](flycastrophe/README.md): the plan, the measurements behind each change, and the
  bench and device-check scripts.
- `core/deadcast/`: Deadcast's own new files, as Deadcast names them. Changes to Flycast's own
  files are marked with `Deadcast:` comments where they come from Deadcast and `Flycastrophe:`
  where they don't.
- Everything else is Flycast. `main` follows Flycast's `master` by merge, through a pull request.

## Credits and licence

Flycast is by flyinghead and its contributors, and grew out of
[reicast](https://github.com/skmp/reicast-emulator). Deadcast, where most of the speed work comes
from, is by tyrannotorus. Fast Depth is an idea from
[nodosumi](https://github.com/cloudwithax/nodosumi) by cloudwithax, written anew for Flycast's
renderer. Any mistakes in the port are Flycastrophe's. Flycastrophe is GPL-2.0, like
Flycast: see [LICENSE](LICENSE). Flycast's own README, with its builds and documentation, is at
[flyinghead/flycast](https://github.com/flyinghead/flycast#readme).
