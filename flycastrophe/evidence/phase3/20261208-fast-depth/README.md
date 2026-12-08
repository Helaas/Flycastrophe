# Fast Depth, an idea of nodosumi's (2026-12-08)

[nodosumi](https://github.com/cloudwithax/nodosumi) by cloudwithax, reviewed through `70c5be7`
(1.4.0) for what Flycastrophe could take. It descends from Redream, so nothing of it applies as
code; its ideas were tried in Flycast's GLES renderer behind environment switches, and the one that
paid became the Fast Depth option. Ledger rows 22 and 23, and the ledger's nodosumi section for
everything else.

One Miniloong Pocket 1 on stock firmware with Leaf, Mali-G52 with driver g13p0, performance
governors. Dev builds without PGO. The bench's still scenes (Crazy Taxi, Sonic Adventure 2) from
their savestates, threaded rendering and the parse thread on, frame skip off. GPU load is Mali's
`utilisation` node sampled twice a second; "GPU ms" is load x 10 / frames rendered a second.

## The idea

Flycast's GLES 3 shaders write `gl_FragDepth`, a logarithm of 1/w, for every fragment. A shader that
writes the depth gets no early depth test, so every hidden fragment is shaded in full. nodosumi's
"fast depth" takes the depth from the vertex shader instead: 1/w is linear across a polygon on
screen, so a linear function of it interpolates exactly.

## The experiment (`experiment/`)

`experiment.patch` on `61993940`, three cores (`cores.sha256`): `FCR_X_FASTDEPTH=1` is nodosumi's
mapping into the 24-bit depth buffer, `=3` a 32-bit float depth buffer with clip space z from 0 to 1,
`FCR_X_DISCARD` drops depth and stencil after the frame, `FCR_X_CLEAR` clears the colour before it.

Uncapped, means of 2 rounds (`speed.txt`; one core, the switches in its environment):

| | Frames a second | GPU ms per frame |
| --- | ---: | ---: |
| Crazy Taxi, 640x480 | 95.9 | 10.00 |
| with fast depth (24-bit) | 98.1 | 6.61 |
| with discard | 96.2 | 10.03 |
| with clear | 96.5 | 9.86 |
| with all three | 99.5 | 6.50 |
| SA2, 640x480 | 121.3 | 7.62 |
| with fast depth (24-bit) | 120.2 | 3.86 |
| with discard | 121.7 | 7.65 |
| with clear | 120.5 | 7.49 |
| with all three | 122.5 | 3.76 |
| Crazy Taxi, 1280x960 | 33.0 | 30.04 |
| with fast depth (24-bit) | 63.4 | 15.57 |
| SA2, 1280x960 | 41.6 | 23.78 |
| with fast depth (24-bit) | 116.4 | 8.30 |

At 640x480 the CPU is the limit, so the frame rate stays and the GPU's time falls by 34% and 49%. At
1280x960 the GPU is the limit and the frame rate about doubles and nearly triples. The float depth
buffer costs about the same as the 24-bit one (`speed.txt`, `float-2x`: 15.63 against 15.66 ms, 8.43
against 8.18 ms, one round). Discard alone changes nothing; the clear is worth about 2%.

**The picture** (`picture-24bit.txt`, `picture-float.txt`): each scene on the base and with the
switch, threaded rendering off, the frames both runs share dumped and compared pixel by pixel.

- nodosumi's 24-bit mapping: five of eleven scenes identical, four within 227 pixels a frame, two
  visibly wrong. Virtua Tennis 2's ad boards hatch where a decal lies on its board
  (`virtuatennis2-24bit.png`, 3.2% of the picture; left the base, middle fast depth, right the
  pixels that differ), and Power Stone 2 shows a band of sky that the base hides
  (`powerstone2-24bit.png`, 37%). Sonic Adventure 2 hatches a far banner (`sa2-24bit.png`). The
  same runs with `FCR_X_FASTDEPTH=2`, the first float switch, are left out of that file: it fell
  back to the 24-bit mapping (below).
- Float depth, on the six scenes that differed: at most 13 pixels a frame (`virtuatennis2-float.png`).

**The driver** (`driver.txt`): g13p0 doesn't list `GL_EXT_clip_control`, but it has
`glClipControlEXT`, takes the call without an error and reads the mode back as set; the picture
check above is with it. Through the libretro GL bindings `glGetStringi(GL_EXTENSIONS, i)` returns
nothing on GLES, which is why the first try at reading the list found no extension at all and fell
back. The driver lists `GL_OES_get_program_binary` and `GL_EXT_disjoint_timer_query`.

**Shader compiles** (`shader-compiles.txt`): Crazy Taxi booted from the BIOS for 45 s compiles 12
programs in 265 ms, 23 ms at the median and 43 ms at most. nodosumi keeps program binaries on disk
and compiles on a thread; not done here.

## The option

`reicast_fcr_fast_depth`, off by default. The vertex shader gives 1/w divided by 131072 as the
depth, up to 65536, and squeezes what is above into the rest of the range; the fragment shaders
don't write `gl_FragDepth`; depth buffers are `GL_DEPTH32F_STENCIL8`; clip space z runs from 0 to 1
while a frame is drawn and is put back after, since RetroArch draws with the same context. The core
looks `glClipControlEXT` up, tries it and reads the mode back; if any of that fails the option does
nothing, and the log says which (`Flycastrophe Fast Depth: on` or why not). Naomi 2 games and Native
Depth Interpolation keep the depth per fragment. A second commit clears the colour of a frame that
isn't clipped, for every game and without an option.

### Speed (`speed.txt`)

`main` is `61993940`. Off and on are the new core (`ec2d499d`) with the option off and on, so main
against off is the colour clear alone. The pull request's last code commit changes the option's
description only; its build was run once more on Crazy Taxi (`cores.sha256`, `fcr-fd4`). Uncapped, means of 2 rounds:

| | Frames a second: main / off / on | GPU ms per frame: main / off / on |
| --- | ---: | ---: |
| Crazy Taxi, 640x480 | 95.9 / 96.6 / 99.5 | 10.10 / 9.93 / **6.60** |
| SA2, 640x480 | 122.2 / 122.2 / 121.8 | 7.66 / 7.48 / **3.85** |
| Crazy Taxi, 960x720 | 52.2 / 53.8 / **92.4** | 18.96 / 18.41 / 10.53 |
| SA2, 960x720 | 66.5 / 69.7 / **115.3** | 14.88 / 14.11 / 6.57 |
| Crazy Taxi, 1280x960 | 32.8 / 33.9 / **63.8** | 30.16 / 29.19 / 15.44 |
| SA2, 1280x960 | 41.5 / 43.6 / **111.4** | 23.84 / 22.69 / 8.48 |

Capped at 60 (one round), main against on:

| | Speed | GPU load |
| --- | ---: | ---: |
| Crazy Taxi, 640x480 | 100% / 100% | 64% / **41%** |
| SA2, 640x480 | 100% / 100% | 49% / **24%** |
| Crazy Taxi, 960x720 | 75% / **100%** | 87% / 69% |
| SA2, 960x720 | 100% / 100% | 94% / **40%** |
| Crazy Taxi, 1280x960 | 50% / **100%** | 90% / 98% |
| SA2, 1280x960 | 63% / **100%** | 89% / 53% |

960x720 is the Miniloong Pocket 1's panel. Crazy Taxi at 1280x960 holds 60 with the GPU at 98%, so
a heavier scene won't.

### The picture (`picture-check.txt`, `tools/fast-depth-check.sh`)

25 scenes, each run on main, with the option off and with it on, threaded rendering off: Crazy Taxi,
Sonic Adventure 2 and Sega Rally 2 from savestates in play, 17 Dreamcast games and 5 arcade games
(NAOMI: Dead or Alive 2 Millennium, Virtua Striker 2; Atomiswave: Dolphin Blue, Fist of the North
Star, Metal Slug 6) booted from the BIOS with no input for 40 s.

- **Main against off** (`hashcmp.py`): 31,396 paired frames, none different. The option off and the
  colour clear change no pixel.
- **Off against on** (`framediff.py`, every frame whose input hash is a multiple of 41): 817 frames
  paired, 729 identical. The other 88 are in 7 scenes and differ by at most 15 pixels, on polygon
  edges: Crazy Taxi (10 at most, every frame), Sonic Adventure 2 (2, every frame), Virtua Tennis 2
  (13), Rayman 2 (15), Power Stone 2 (2), Power Stone (1), Dolphin Blue (1). `rayman2-worst.png`,
  `virtuatennis2-worst.png` and `crazy-taxi-worst.png` are the worst pairs (left off, middle on,
  right the pixels that differ).
- Every on run logged `Flycastrophe Fast Depth: on`.

Thin spots: in 40 s without input Ikaruga, Project Justice, Dynamite Cop, Marvel vs. Capcom 2, Rez,
Crazy Taxi 2, Metal Slug 6 and Virtua Striker 2 pair about 340 to 440 frames, mostly the BIOS and
logos, so they say little about 3D scenes.

Not checked: Naomi 2 (no game on this unit; the option is off for it), another driver (Leaf on
xylem's g29p1, Panfrost), play beyond these scenes, a PGO build, battery life.

## Files

- `experiment/`: the patch, `speed.txt` (all of the experiment's runs), the two picture checks, the
  driver's version and extension list, the shader compile times, four frames.
- `speed.txt`, `picture-check.txt`, three worst frames: the option as merged.
- `cores.sha256`: the cores measured. `fcr-nodo*` are the experiment's, `fcr-main6199` is main,
  `fcr-fd3` is `ec2d499d`.
- `tools/`: the scripts as run, from the bench folder's `evidence/fcr-nodosumi-20261208/`.
  `run-matrix.sh`, `picture-check.sh` and `picture-check3.sh` are the experiment's;
  `fast-depth-check.sh` and `speed.sh` the option's. They call `perf-run-gpu.sh`, `gpusum.py` and
  `framediff.py`, now in [bench](../../../bench/README.md).
