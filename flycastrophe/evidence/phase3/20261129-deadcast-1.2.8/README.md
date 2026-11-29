# Deadcast 1.2.8's dynarec (2026-11-29)

Deadcast `d3fe0ee2` and `cb708ea1`, its 1.2.8 release. Ledger row 21.

## What came over

Both commits' core changes, without Deadcast's scripted test input (`maple_cfg.cpp`). The diff from
Deadcast 1.2.7 applied to `8981ec53` with no other conflict; what still differs from Deadcast in
`rec_arm64.cpp` is the two options (Fast Vector Math, Idle Loop Skip).

- Under the MMU (Windows CE games): R0-R15, T and FR0-FR15 pinned as they already were without it; the
  store queue's flush to the TA and to RAM, store queue stores and timer reads inline; a dispatch cache
  of 16,384 entries with a hashed index, kernel addresses included; the block list on disk.
- Every game: the cycle counter in w7, a block's exit before its out-of-line code, FP pairs through D
  registers, signed immediates, the timeslice check out of line, dead carries left out.

## Speed

Dev builds without PGO on one MLP1, performance governors, frame skip off. Base is `8981ec53`
(0.3.0's code). Means over the rounds, the runs in `speed.txt`.

| | Base | Port |
| --- | ---: | ---: |
| Sega Rally 2, race, uncapped: speed (2 rounds) | 126.7% | **176.6%** |
| Sega Rally 2, race, capped, throttle held: speed / SH4 thread (3 rounds) | 98.8% / 77% | 99.7% / **53%** |
| Armada, base, uncapped: speed (2 rounds) | 126.0% | **171.1%** |
| Armada, capped, flying: speed / SH4 thread (2 rounds) | 100.2% / 88% | 100.3% / **61%** |
| SA2, still scene, uncapped: speed (3 rounds) | 190.2% | **202.2%** |
| Crazy Taxi, still scene, uncapped: speed / SH4 thread (3 rounds) | 153.6% / 78% | 154.7% / 72% |

Crazy Taxi is limited by the renderer, so its speed does not move. Sega Rally 2's and Armada's
uncapped runs last a fixed real time, so the faster core gets further into the scene. Sega Rally 2's
race, near its end, falls to about 93% for two seconds on both cores. Its attract demo, whose time goes
to whole-TLB flushes, was not timed.

## Checks

- **Same picture:** `frame-check.sh` over 25 games, threaded rendering off: 20,317 paired frames, none
  different (`frame-check.txt`). Capcom vs. SNK, GGXX and VF4 pair few frames (13, 5, 7). Rez's first two
  runs failed to start, on the base core too; run again, it pairs.
- **Block list under the MMU** (`cache-states.txt`): Sega Rally 2 compiles 6,769 of 7,195 blocks ahead in
  0.44-0.48 s on a state load, Armada 5,061 of 5,394 in 0.34-0.38 s; before, Windows CE games had no
  list. Six state loads in play in each of Sega Rally 2, Armada and SA2: no error.
- **Fast Vector Math and Idle Loop Skip off:** Sega Rally 2, Armada and SA2 run (167%, 152%, 161%).
- **Read against our own changes:** the store path that uses x7 as scratch (Deadcast has it too) is only
  compiled without a window, where nothing is pinned.

Not checked: play beyond these scenes, games with rewind or run-ahead, a PGO build.

## A crash on exit, not from this port

One Armada run of the port, of the benches' last round, crashed while RetroArch unloaded the game
(`exit-crash.txt`). The address is in `parseLoop` (row 09): `renderer->Parse` with no renderer. RetroArch
destroys the GL context, and with it the renderer, before it unloads the game; `parseStop` joins the parse
thread, but the emulation thread still runs and a frame it queues then starts the thread again
(`parseQueued`). `Renderer_if.cpp` is the same on the base, so the base can do it too; only the port has
been seen to, once. Crashing there skips the rest of the unload (the block list is not saved). Not fixed here.

## The stack protector, off

Deadcast `a74f88b6` turned the stack protector off in its Brick build, together with a sample profile.
The toolchain's compiler wrapper turns on `-fstack-protector-strong`; `-fno-stack-protector` takes the
port's 1,147 checks to 0. The same code with and without it, 4 rounds, uncapped (`stack-protector.txt`):

| | With | Without |
| --- | ---: | ---: |
| Crazy Taxi: speed / SH4 thread | 154.3% / 73% | 156.5% / 68% |
| SA2: speed | 206.2% | 207.8% |
| NFL 2K2, saved play, emulated seconds 2-25: speed | 94.0% | 95.6% |
| Armada: speed | 171.0% | 171.5% |
| AICA thread, ms per emulated second: Crazy Taxi / SA2 / NFL 2K2 / Armada | 120.7 / 102.9 / 172.4 / 103.3 | 121.0 / 103.3 / 170.2 / 104.9 |

0.3-1.7% faster, the AICA thread unchanged; NFL 2K2's and SA2's rounds overlap, and Armada's do. It is a
pak build flag, so it is not part of this change.
