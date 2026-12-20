# Block lookup by a pc's bits 1-24 with 16 MB of RAM (2026-12-20)

Deadcast `38787518`, ledger row 27. `fpcb`, the table from a pc to its compiled block, is indexed by a pc's bits 1-24
whatever the RAM size (`FPCA` in `blockmanager.cpp`). The arm64 dispatchers looked it up by bits 1-23 when the machine
has 16 MB, as a Dreamcast does. The two agree in RAM's first mirror (`0x8C`, bit 24 clear) and not in the second
(`0x8D`, bit 24 set, and so `0x8F`): there the lookup missed the block just compiled, and compiling it again ended in
`Verify Failed` in `bm_AddBlock`, which aborts RetroArch. `FPCB_BITS` is now used in all three lookups: the inline one
of a jump through a register, the main loop's, and the one under the MMU.

Base is `20561dbe`, new is the commit with the fix. Both were built with `xylem-toolchain` (digest `060271ce…`) and
without a profile (`cores.sha256`), and run on one Miniloong Pocket 1 (White) on Xylem with the scripts in
[bench/xylem](../../../bench/xylem/README.md).

## The fault itself (`mirror-test.txt`)

`mirror-elf.py` writes programs of four instructions that jump to themselves through a register, at `0x8C010100` or
at the same place in the second mirror, `0x8D010100`, without the MMU and with it.

| Loop at | MMU | Base | New |
| --- | --- | --- | --- |
| `0x8C010100` | off | runs | runs |
| `0x8D010100` | off | **aborts, `Verify Failed`** | runs |
| `0x8C010100` | on | runs | runs |
| `0x8D010100` | on | **aborts, `Verify Failed`** | runs |

No game here is known to run code from the second mirror; none of those below failed on base.

## Sega Rally 2 from the BIOS (`sega-rally-2-boot.txt`)

Both cores go past the Windows CE screen, where this game hangs with Deadcast's `054f72c0`, through loading and into
the 3D attract, at the same speed, over 90 s. The input loop was meant to start a race; on both cores the game was in
its attract at the end, so the race itself is covered by the savestate below only.

## The picture (`picture-check.txt`)

15 scenes, threaded rendering off: six savestates (Crazy Taxi, SA2, Sega Rally 2's race, Spider-Man, Sonic Adventure,
Phantasy Star Online Ver. 2) and nine boots without input (Sega Rally 2 for 60 s, Dead or Alive 2, Power Stone,
Soulcalibur, Grandia II, Virtua Fighter 3tb, and on the arcade boards Capcom vs. SNK, Virtua Fighter 4 and Dolphin Blue).

- By input: 26,607 different frames drawn from the same input by both, all the same picture.
- In drawing order: 12 of the 15 are the same frame by frame, Sega Rally 2's boot among them. Virtua Fighter 3tb has the
  one frame that also differed between older cores. Capcom vs. SNK differs in 11 frames, and in 63 between two runs of
  base. Sonic Adventure left base's path at frame 747, so it ran four more times on each core: 1 of base's 5 runs and 2
  of new's 5 leave the path the others share. So it varies on both; 5 runs don't tell whether equally often.

## Speed (`speed.txt`)

Uncapped, 640x480, CPU at 1416 MHz and GPU at 600 MHz, means of 4 rounds in alternating order; no run throttled.

| | Base | New | |
| --- | ---: | ---: | ---: |
| Crazy Taxi | 139.0% | 140.3% | +0.9% |
| SA2 | 184.8% | 184.3% | -0.3% |
| Sega Rally 2's race | 168.3% | 169.1% | +0.5% |

All within the rounds' spread.

## Not checked

A core trained with a profile, another unit, long play, 32 MB machines beyond the NAOMI games above (their index did not
change), and the arm32 and x86 recompilers, which this core doesn't build.
