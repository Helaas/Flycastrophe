# Bench and device checks

A snapshot (2026-11-08) of the scripts behind [the evidence](../evidence/). They ran from the UMRK
workspace's bench folder, `tmp/dc-core-bench`, which is what the evidence READMEs call it; that
folder also holds the data this repository leaves out (below). The layout here matches it, so the
scripts' relative references still line up.

## What runs where

The host is a Mac with `adb`; the device is a Miniloong Pocket 1 with Leaf. Each run copies a core
to `/userdata/dc-core-bench/cores`, writes a Leaf-like `retroarch.cfg` there, pauses Leaf's
launcher, starts Leaf's own RetroArch on a game with a savestate, samples it over RetroArch's
command port (`GET_PERF_INFO`), takes screenshots, and puts the launcher back. Audio is on:
`write_ra_cfg` sets `audio_mute_enable = "false"` (the "muted" note in `lib-bench.sh`'s header
predates that).

| File | Use |
| --- | --- |
| `lib-bench.sh` | Shared helpers: device paths, arms to core files, savestate families, the RetroArch config, launcher pause and resume, screenshots. `core-options-arm-<arm>.cfg` gives one arm its own core options. |
| `flycastrophe/bench.sh` | The bench: `ARMS="a b" [UNCAPPED=1] [REPLAY=1] [TAG=x] flycastrophe/bench.sh ROUNDS WARMUP SECONDS`. Interleaves the arms each round, cools the SoC between runs, writes a suite folder and its summary. `STATE_FAMILY` loads another generation's savestates; `arm-env-<arm>.sh` gives an arm lines for its launch script (environment). |
| `flycastrophe/summarize.py` | The suite summary: fps median/p5/min from frame-counter deltas, frame-time p95, underruns, per-thread CPU, each arm against the first. |
| `flycastrophe/profile-run.sh`, `flycastrophe/profsum.py` | Deadcast profiler runs (`DEADCAST_PROF`, with `FLYCASTROPHE_PERF=1`) on the bench states, uncapped, then QUIT so the core dumps; `profsum.py DUMP LINK_MAP` names the samples from the core's linker map (Flycastrophe-pak `LINK_MAP=1`), per thread, with the GL driver's time by caller and the SH4 blocks by guest cycles. |
| `flycastrophe/perf-run.sh`, `flycastrophe/perfsum.py` | Runs measured by the core itself: games from a savestate or from the BIOS, each run with its own environment, `FLYCASTROPHE_PERF=1` on, RetroArch's log pulled; `perfsum.py` gives speed, frames rendered, thread CPU, render time and draws per run, also over a span of emulated time (for a game that isn't a still scene). |
| `flycastrophe/perf-run-gpu.sh`, `flycastrophe/gpusum.py` | `perf-run.sh` with the GPU's load sampled twice a second from Mali's `utilisation` node into `<run>.gpu`; `gpusum.py DIR` adds it to each run's line, with the GPU's time per rendered frame (load x 10 / frames a second). For changes that move work on the graphics chip, which the frame rate only shows once the chip is the limit. |
| `flycastrophe/framediff.py` | For a renderer change that may move a few pixels, which the hashes can only call different: with `FLYCASTROPHE_GLHASH=1`, `FLYCASTROPHE_GLDUMPDIR=<folder on the device>` and `FLYCASTROPHE_GLDUMPMOD=<n>`, the core writes every frame whose input hash is a multiple of n, named by that hash, so two runs dump the same frames. `framediff.py BASE_DIR NEW_DIR [WORST.png]` pairs them and counts the pixels that differ, at all and by 16 or more in a channel; the worst pair goes side by side into the PNG with the differing pixels marked. |
| `flycastrophe/hashcmp.py`, `flycastrophe/raw2png.py` | The same-picture check for renderer changes: with `FLYCASTROPHE_GLHASH=1` the core logs, per frame, a hash of what the frame was drawn from and a hash of its pixels; `hashcmp.py A.log B.log [CONTROL.log]` pairs two runs' frames by the first and compares the second, setting aside the frames a second run of A's build doesn't reproduce. In this mode the core zeroes the part of a decode buffer a texture doesn't fill (a video's edge column would differ from run to run otherwise). `FLYCASTROPHE_GLDUMP=<input hash>:<file>` dumps that frame, `raw2png.py` makes it a PNG. |
| `flycastrophe/pgo-train.sh` | PGO training: plays an instrumented core (Flycastrophe-pak `PGO=generate`) on upstream issues' savestates and attract demos, quits RetroArch cleanly after each so libgcov writes the counters, and pulls the `.gcda` files. Crazy Taxi and SA2 stay out of training. |
| `flycastrophe/record-replay.sh` | Records a RetroArch input replay from a savestate. Replays diverge between cores under threaded rendering, so they're a secondary measure. |
| `verify_state.py` | Refuses a truncated savestate before a run. |
| `rapad.c`, `drive-loop.sh`, `drive-*.txt` | RetroArch's network gamepad (`rapad`, built static for aarch64) and the input scripts it loops for driving runs. |
| `core-options.cfg` | The bench's core options: threaded rendering, per-strip sorting, DSP off, 640x480, fast GD-ROM loading, auto frame skip off. |
| `core-options-fcrskip.cfg` | The same with Auto Skip Frame at Maximum (frame-skip tests). |
| `core-options-arm-fastumrk.cfg` | Leaf's shipped options for FlyCast Fast UMRK over the bench's. |
| `device-checks/boot-check.sh` | Boots a ROM on one or more arms, screenshots at set times. |
| `device-checks/checklist.sh` | The 17-game boot checklist: copies each game to the bench folder (or boots it in place with `CARD=1`), screenshots, QUIT, removes it. Needs `BIOS_DIR` for the arcade BIOS. |
| `device-checks/frame-check.sh` | The same-picture check over 25 games (Dreamcast, NAOMI, NAOMI 2, Atomiswave): each booted from the BIOS on a base and a new core with frame hashes on and threaded rendering off (with it on, a texture rewritten while it is decoded makes about 1% of some games' frames differ between two runs of one core), compared with `hashcmp.py`; a control run of the base where frames still differ. |
| `device-checks/cache-check.sh` | Two runs of one game, stopped with QUIT or SIGTERM, to check the code cache's save and warm-up. |
| `device-checks/step.sh`, `daytona-check.sh`, `drive-daytona.txt` | Step through a game's menus one button at a time with a screenshot after each (Daytona USA 2001's decals). |
| `device-checks/vf4-check.sh` | Virtua Fighter 4 (Naomi 2) lighting check. |

The Pak Rat lifecycle script sits with its evidence:
[evidence/phase3/20261108-pakrat-lifecycle](../evidence/phase3/20261108-pakrat-lifecycle/).

## Not included

- **Savestates and replays** (`states/`, `replays/`, about 125 MB): snapshots of commercial games'
  memory, which don't belong in a public repository. Each is made from a game you own:
  `record-replay.sh` makes replays, and the states are RetroArch saves at the scene the evidence
  describes.
- **ROMs, BIOS and the cores under test** (`out/`).
- **Older UMRK bench scripts** in the same folder that Flycastrophe didn't use.
