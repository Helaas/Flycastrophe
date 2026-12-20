# Flycastrophe port ledger

What Flycastrophe has taken from [Deadcast](https://github.com/tyrannotorus/emulator-dreamcast-deadcast),
what it left out, and why. What Flycastrophe is, how fast it is and how to build it:
[README.md](README.md). The plan and the measurements behind each row: [flycastrophe/](flycastrophe/README.md).

## Keeping up with both upstreams

- **Flycast:** `main` follows `upstream/master` by merge, through a pull request. No rebases,
  no force-pushes. `README.md` is Flycastrophe's own: on a merge conflict there, keep ours and look
  at what upstream changed.
- **Deadcast** has no shared history with Flycast (its tree is Flycast `1b63c8a` plus its own
  squashed work), so its changes arrive as file diffs. Each port is one pull request, each
  commit names the Deadcast commit it takes from, and this ledger records the outcome.

## Ledger

Deadcast reviewed through **`0f3a1646`** (1.3.2, 2026-12-18).

Status: **ported** (taken as is), **adapted** (taken with Flycastrophe glue), **pending** (not yet
done), **skipped** (will not be taken, with the reason).

| # | Topic | Deadcast source | Option / switch | Status |
| --- | --- | --- | --- | --- |
| 00 | Bootstrap: `FLYCASTROPHE` switch, own VMU folder, GL4 out | none | `-DFLYCASTROPHE=ON` | done |
| 01 | Perf counters (core only) | `3e3b549579` profiler, `110019952a`, `12fe9e85fe`, `117a12188d`, `055a8c6701`, `6c0c3f68a6` | env `FLYCASTROPHE_PERF=1` | adapted: the perf line's names and format, the part that applies under RetroArch (emulated vblanks, lag, renders, the SH4, render and AICA threads' CPU, waits, texture updates and repeats, compiles, wait loops, MMU); no presenter, GPU, audio backend or trace parts; Deadcast's sampling profiler came with row 04; GL draws, program and texture changes per render added 2026-11-09. The sampling profiler (`DEADCAST_PROF`) came with the dynarec unit but was never started: wired up 2026-11-09 (emulation, AICA, parse and render threads, dumped at unload; a restarted thread keeps its slot) |
| 02 | Texture DMA unprotect | `9cda9c4082` | none | ported |
| 02b | CHD read-ahead | `3e3b549579` chd.cpp | none | skipped: disc reads take under 1% of a thread on the MLP1. Timed per read: Crazy Taxi's city streaming 606 ms without, 670 ms with (one 26 ms wait on a prefetch in flight); SA2 and CD audio (Sega Rally 2) reads halved to quartered, but they were 3-5 ms a second |
| 03 | AICA thread (netplay journal stripped) | `3e3b549579`, `3299519ff9`, AICA half of `d1be34d557`, `52cfec5` | `reicast_fcr_threaded_audio` (on) | ported; GD-ROM sector reads locked (`imgread/common.cpp`), since CD audio reads the disc from the AICA thread; Flycastrophe stops the thread as a game unloads (RetroArch unloads the core without `term()`) |
| 04 | 4 GB memory window + fault rewrite | `3e3b549579` addrspace, posix_vmem, virtmem, sh4_mmr | none | ported with 05, 06, 07, 13 as one dynarec unit (SA2 +23.2%, Crazy Taxi +2.0%) |
| 05 | Pinned-register dynarec, thunks, inline IRQ, SQ to TA direct | `3e3b549579`, `d1be34d557`, `f42955105f` | none (Deadcast has no switch) | ported (dynarec unit, row 04) |
| 06 | NEON fipr/ftrv | `3e3b549579` rec_arm64 | `reicast_fcr_fast_fipr` (on) | ported (dynarec unit, row 04); with row 07 worth ~3% on SA2 |
| 07 | Idle-loop skips | `3e3b549579`, `b1b0cb1744` | `reicast_fcr_idle_loop_skip` (on) | ported (dynarec unit, row 04); Flycastrophe adds the Katana library's callback wait (2026-11-09: Sonic Adventure 2, Crazy Taxi, Sonic Adventure, Power Stone; uncapped SA2 +8.5%, `flycastrophe/evidence/phase3/20261109-katana-callback-wait/`) |
| 08 | 28-byte vertex, Naomi 2 normals in their own GL buffer | `3e3b549579` ta_ctx.h, ta_vtx.cpp, elan.cpp, sorter.cpp | none | adapted (Crazy Taxi +1.6%, SA2 +0.5%; VF4 lighting checked) |
| 09 | TA parse thread (GL: textures fetched on RetroArch's thread) | `3e3b549579` Renderer_if.cpp, ta_ctx.cpp, ta_vtx.cpp | `reicast_fcr_parse_thread` (on) | ported (Crazy Taxi +10.1%, SA2 -2.6%). Flycastrophe: a frame queued after RetroArch destroys the GL context no longer restarts the thread, which hung or crashed RetroArch on exit (`flycastrophe/evidence/phase3/20261130-parse-exit/`) |
| 10 | Unchanged textures not re-uploaded | `3e3b549579` TexCache, `ff68543516` (TexCache part) | none | ported; neutral on the bench (Crazy Taxi -0.2%, SA2 -1.4%, within noise), for games that rewrite textures unchanged |
| 11 | Frameskip on lag, audio fill | `f212a71804`, `1b8db315e8` | `reicast_auto_skip_frame` (Maximum) | adapted: skip on lag (`f212a71804`), lag credited for running ahead (RetroArch paces the SH4 in bursts); audio veto `1b8db315e8` skipped (RetroArch's buffer reads 20-100% full on Leaf while underrunning, so it vetoed every skip). Full clock: no skips. At 1.1 GHz: Crazy Taxi underruns 32.7% to 1.2% for 49.5 to 47.0 fps shown. Under RetroArch a vblank interval counts at most one frame of lateness and lag over 0 fades 2% a vblank, since audio sync holds the SH4 to real time and nothing else worked lag off: a fresh boot's first Crazy Taxi level load had skipped up to 2 frames in 3 for 10 s (`flycastrophe/evidence/phase3/20261108-first-load-lag/`) |
| 12 | Sorting heuristics, Daytona exception, fast GD-ROM load default | `3e3b549579` ta_util, `564410027b`, `a7ed1b550b` | default change | ported; Flycastrophe also sorts the European Daytona disc (`MK-5103750`) per triangle, decals checked in its attract race; neutral on the bench |
| 13 | MMU windows, versioned block cache (Windows CE) | `3e3b549579` mmuwindows, `a7ed1b550b` | none | ported (dynarec unit, row 04); Sega Rally 2 attract checked |
| 14 | Code cache on disk | `9909d48688`, `f42955105f` | none | adapted: `<content>.blocks` in RetroArch's save directory (`Saves/Flycastrophe/` under Leaf), written on a normal quit; no warm-up within 2 s of the last (rewind, run-ahead); each recorded block's code checked before it is decoded (a list from another save of the game made RetroArch abort, found with an upstream issue's state); Crazy Taxi 5890 blocks in 313 ms, SA2 7741 in 433 ms. Since row 17, Deadcast's own checks (a versioned list, protected blocks only) |
| 15 | Runs of one-triangle modifier volumes in one draw | `3e3b549579` Vulkan `drawer.cpp`, `pipeline.cpp` | none | adapted: Deadcast's is in its Vulkan renderer, this is the same rule in the GLES one. A volume of one triangle sets (or clears) the stencil's area bit where the triangle is in front, so a run of them with the same mode, culling and tile clip is one draw instead of two each. NFL 2K2 has about 1,000 such shadow volumes a frame: 2,585 to 815 draws a frame. With row 16, a saved play goes from 52% to 95% speed; frames identical (`flycastrophe/evidence/phase3/20261110-draw-calls/`) |
| 16 | Vertex range with every indexed draw | none (Flycastrophe's) | none | done: the index buffer is new every frame, so Mali read each draw's indices to find the vertices it uses, about 5 us a draw. The parser records each polygon's range and the renderer draws with `glDrawRangeElements`. Uncapped Crazy Taxi +24.0%, SA2 +13.0% (then limited by the SH4 thread); frames identical in 25 games (same folder) |
| 17 | Faster SH4 dynarec: writes next to code, store queue and timer accesses inline, FR0-FR15 pinned, on-chip RAM at `7E000000`, a code page unlocked when its last block goes | Deadcast PR #2: `84803c4`, `330b4d6`, `87e42bf`, `59fd4db`, `9910de3`, `3fd6b02`, `1fa00cb`, `c3e83b5`, `6084a68`, `d872c22`, `f28de39` | none (Deadcast has no switch) | ported; row 06's switch kept (with it off, the exact op is called through the full thunk, which keeps the pinned FR registers), Deadcast's code cache checks replace row 14's. It takes work off the emulation thread rather than adding frames where the renderer is the limit: NFL 2K2's saved play 43% to 35% of a core at the same speed (19% less SH4 time per emulated second); the BIOS boot animation 91% to 103% speed; DOA2 and Project Justice boots 11% and 26% less SH4 time per emulated second (`flycastrophe/evidence/phase3/20261110-deadcast-pr2/`) |
| 18 | Per-polygon setup trimmed in the GLES renderer | none (Flycastrophe's) | none | done: no GL call changes. The GL state cache finds a texture's parameters once per bind, not once per parameter; the polygon loop prefetches the next polygon and its texture record; `GetProgram` remembers its last result. About 0.4 ms off a render where the renderer is the limit: SA2's City Escape 13.03 to 12.62 ms, uncapped Crazy Taxi 8.96 to 8.58 ms; frames identical in 28 scenes (`flycastrophe/evidence/phase3/20261111-poly-setup-trim/`) |
| 19 | Translucent polygons that share no pixel pass each other | none (Flycastrophe's, #32) | `reicast_fcr_translucent_regroup` (on from 0.4.0) | done: on the parse thread, before the translucent index, a polygon joins an earlier one drawn the same way when its screen box is apart from every polygon it passes, so the index merges them; each pixel keeps its polygons in order. Per-Strip sorting and presorted lists, primitive restart only. NFL 2K2's saved play 95% to 107% speed (789 to 555 draws), uncapped Crazy Taxi +4%; frames identical over 28 scenes (`flycastrophe/evidence/phase3/20261119-translucent-regroup/`) |
| 20 | Code cache 32 MB | none (Flycastrophe's) | none | done: the 10 MB cache never reuses the space of dropped blocks, and SA2 booted from the BIOS filled it in 326 s of attract stages (6.7 MB live, 3.5 MB dropped); emptying it mid-stage recompiled 7,119 blocks in 0.9 s, 20% speed that second. With 32 MB the same run has no reset. The cache sits in `.text`: the core is 23 MB larger on the card, 24 KB larger gzipped. Each reset is now logged with its reason (`flycastrophe/evidence/phase3/20261119-sa2-code-cache/`) |
| 21 | Dynarec for Windows CE games, pinned cycle counter | `d3fe0ee2`, `cb708ea1` | none (Deadcast has no switch) | ported, without Deadcast's scripted test input: under the MMU the registers pinned, store queue flushes and timer reads inline, a larger dispatch cache and the block list on disk; for every game the cycle counter in w7 and block exits before their out-of-line code. Sega Rally 2's race 127% to 177% uncapped, Armada 126% to 171% (capped, the SH4 thread 77% to 53% and 88% to 61%), SA2 +6%, Crazy Taxi unchanged (renderer); frames identical in 25 games (`flycastrophe/evidence/phase3/20261129-deadcast-1.2.8/`) |
| 22 | Fast Depth | none (nodosumi's idea) | none | not taken: PR #44 stays open. Xylem's Mali driver g29p1 exports `glClipControlEXT`, takes the call without an error and ignores it (a clip z of 0.5 still lands at window depth 0.75; `GL_CLIP_DEPTH_MODE_EXT` reads back `GL_INVALID_ENUM`; `GL_EXT_clip_control` not listed), so the option turns itself off there. Without clip control only the 24-bit mapping is left, which showed wrong pixels (`flycastrophe/evidence/phase3/20261219-leaf-1.0-xylem/`) |
| 23 | A frame that isn't clipped has its colour cleared | none (after nodosumi's tile-GPU pass, `d9376b6`) | none | done: uncapped on Xylem Crazy Taxi +5.4%, SA2 +5.5% at 640x480, +3.7% and +5.0% at 960x720; the background plane covers such a frame, so the picture is the same (34 scenes). With framebuffer emulation or a very wide picture it may not reach the edge, which then shows the border colour instead of the last frame (same folder) |
| 24 | A texture's VRAM read once per update | `ada12c89` | none | adapted: no upload worker here, one buffer a thread; the whole of a twiddled texture is copied (Deadcast's copy is short for a paletted one at the end of VRAM) |
| 25 | Fast GD-ROM loading never slower than the hardware | `e7163f94` | none | ported; for CDI images (Hydro Thunder, Rush 2049 in Deadcast's report); no CDI image tried here |
| 26 | GetTickCount left to Windows CE's kernel | `054f72c0` | none | skipped: Deadcast did it because Sega Rally 2 (USA) hung after loading, but here the same game hangs at its Windows CE screen with it, and boots and races without it (`flycastrophe/evidence/phase3/20261219-leaf-1.0-xylem/`) |
| 27 | Block lookup by a pc's bits 1-24 also with 16 MB of RAM | `38787518` | none | ported: `fpcb` is indexed by bits 1-24, but the arm64 dispatchers looked a 16 MB machine's pc up by bits 1-23, so code in RAM's `0x8D`/`0x8F` mirrors was compiled again over itself (`Verify Failed` in `bm_AddBlock`) (`flycastrophe/evidence/phase3/20261220-fpcb-bits/`) |

Since `82b57f2571`: `52cfec5` (Threaded Audio on by default) ported with row 03; `9ffccd7c7f`
(frame skip always at its most) taken as row 11's default, with the option kept; `b5854cb951`
(Options pages, `ui/`), `039413c` (1.2.4), `6822371` (Pak Store screenshots) and `b24817b`
(README) have nothing for a libretro core.

Since `b24817b`: Deadcast PR #2 is row 17. Its `0244915` and `3ecb3a0` (native loops for the 2K
engine) were taken out again in `5d46c54`; `de2c4f6` (trilinear alpha) is in the Vulkan renderer,
which Flycastrophe doesn't build; `a7f9a6b` (1.2.5) has nothing for a libretro core.

Since `a7f9a6b`: `d3fe0ee2` and `cb708ea1` (1.2.8) are row 21. `daaaca5`, `2c7d09a`, `956b1f0` and
`0e70f3c` are Flycastrophe's own rows 07, 20, 19 and 18, taken by Deadcast; `404625a` and `11aefe2`
make row 19 always on there, after a triangle-by-triangle check (an option here, on by default since #42). `a74f88b` is
Deadcast's build flags (no stack protector, a sample profile; row 21's evidence measures the first).
The Options pages, bench switches, versions and README have nothing for a libretro core.

Since `18788b0` (1.3.0 to 1.3.2): rows 24 to 27. The H700 and Vulkan work, per-game shader cache,
Change Disc, the Recomp Store's own curl and the test drivers have nothing for a libretro core.

Rows 04, 05, 06, 07 and 13 are interleaved in Deadcast's `rec_arm64.cpp` and depend on each other,
so they were ported as one unit (Deadcast's files as Deadcast has them, then Flycastrophe's option
glue), not one pull request per row.

### Skipped

Vulkan renderer work. Flycastrophe renders with GLES because on the Miniloong Pocket 1 the
SH4 thread, not the renderer, is the limit, and Vulkan through Leaf's Weston measured 1-2% slower
than GLES with the stock core:

- GpuAllocator replacing VMA (`core/rend/vulkan/allocator.*`).
- Precompiled SPIR-V and specialization constants (`core/rend/vulkan/shaders/`).
- Descriptor cache, bind skipping, lazy depth buffers, GPU timer (`drawer`, `pipeline`,
  `commandpool`, `gputimer.h`). Its batched modifier volumes are row 15, done for GLES.
- The texture upload worker's decode into Vulkan staging memory (`ff68543516`); GL reports the
  hook as unsupported and uploads as before.
- Handing the Vulkan image straight to the frontend; Vulkan renderer perf counters.
- The Vulkan per-pixel (OIT) renderer, and on GL the GL4 per-pixel renderer (no second volume
  to draw with the 28-byte vertex).

Not part of a libretro core: the recomp system, `ui/`, the store, Deadcast's menu,
`linux-dist/main.cpp`, `shell/brick/*`, the Brick panel presenter (`panel.cpp`) and its DSI
register write (`f8e4afe003`), the SDL audio backend (`b7537ce331`, `399d2f674f`), netplay and
link cable (`395653a2a1`, `821fd559d8`, `8e68988667`), forced NTSC/VGA, `fc84aa2d87`,
`56d273596c`, `82b57f2571` (per-game settings in Deadcast's menu).

### Upstream Flycast

`main` merged `upstream/master` through `ec8e7148` (2026-12-19). What reaches this core: GL texture
storage recreated when size or format changes (#2604); RTT copy to VRAM for Pia Carrott 2 and
Shinki Sekai Evolution; `reios` `readSectors` size; Vblank Pacing with threaded rendering (an
option that is off); decrypted Naomi carts.

From `upstream/dev`, only the AICA G2 DMA commits `cd89ae96`, `98ceceed`, `63e7d91a` and `1b3dd222`
were taken (transfer rate 50 to 7.9 MiB/s, copy at the end of the transfer, abort through
`SB_ADEN`; upstream issue #2525). Flycastrophe adds its own fixes on top: the copy uses the values
the transfer was started with, its time is capped at the scheduler's one second (8 MB would abort),
and a reset drops it.
