# The candidates for Leaf 1.0, on Xylem (2026-12-19)

Leaf 1.0 runs on Xylem only and makes Flycastrophe its default Dreamcast, NAOMI and Atomiswave core. This is the
test of what could go in first, against `main` `61993940` (0.4.0's code). One Miniloong Pocket 1 on xylem beta 1.1,
Mali-G52 with driver g29p1, Leaf's RetroArch under Weston, over SSH. Every core was built with `xylem-toolchain`
(GCC 15.2, digest `060271ce…`) and without a profile, so the candidates are compared like with like.
The scripts are in [bench/xylem](../../../bench/xylem/README.md).

| Candidate | Taken | Why |
| --- | --- | --- |
| Fast Depth (#44, row 22) | no | it can't turn on with this driver |
| Colour clear of an unclipped frame, from #44 (row 23) | yes | about 5% more speed where drawing is the limit, the same picture |
| Upstream Flycast `master` through `ec8e7148` | yes | no speed change, the same picture |
| AICA G2 DMA from upstream's `dev` | yes, with fixes of our own | no speed change, the same sound and picture; upstream reports it fixes sound in several games |
| Deadcast 1.3.x: textures read once (row 24) | yes, with a fix of our own | no speed change beyond noise, the same picture |
| Deadcast 1.3.x: fast GD-ROM loading (row 25) | yes | nothing changes in the games here; the CDI images it is for weren't tried |
| Deadcast 1.3.x: GetTickCount (row 26) | **no** | Sega Rally 2 hangs at its Windows CE screen with it |

## Fast Depth and g29p1 (`clip-control/`)

Fast Depth needs clip space z to run from 0 to 1, which takes `glClipControlEXT`. The stock system's g13p0 driver
honours the call. g29p1 exports it, takes it without an error and ignores it: `clip.c` draws a triangle at clip z 0.5
and finds its window depth at 0.75 before and after, where 0.5 would be right. `GL_CLIP_DEPTH_MODE_EXT` can't be read
(`GL_INVALID_ENUM`) and `GL_EXT_clip_control` isn't listed. The core notices and leaves the option off
(`core-log.txt`), so #44 changes nothing on Xylem. Without clip control only a 24-bit mapping is left, and that one
showed wrong pixels ([20261208-fast-depth](https://github.com/Helaas/Flycastrophe/pull/44)).

## Speed (`speed.txt`)

Uncapped, still scenes, 640x480, means of 2 rounds, the second in reverse order. A unit at full clock reaches 70 C
within 15 s of this and throttles, so every run has the CPU at 1416 MHz and the GPU at 600 MHz, and none throttled.

| | Crazy Taxi | SA2 | Sega Rally 2 (4 rounds) |
| --- | ---: | ---: | ---: |
| `main` | 130.3% | 173.1% | 164.9% |
| upstream `master` | 129.0% | 172.9% | 165.9% |
| colour clear | **137.3%** | **182.5%** | |
| AICA DMA | 129.5% | 172.1% | 165.2% |
| Deadcast 1.3.x | 128.2% | 171.4% | |
| all of them | **138.0%** | **182.0%** | |
| 0.4.0 as released (old toolchain, with its profile) | 131.3% | 176.9% | |

At 960x720 the colour clear gives 84.5 to 87.6% in Crazy Taxi and 98.3 to 103.2% in SA2. In the first two rounds of
Sega Rally 2 `main` ran first and last and looked 4 to 6% slower than everything else; the 4 rounds with it in the
middle show that was its place in the order. These runs are from before the review's
fixes below, and with GetTickCount still in.

## The picture (`picture-check.txt`)

34 scenes: the bench's savestates (Crazy Taxi, SA2 in play and in a cutscene, Sega Rally 2's race), five from upstream
issues (Spider-Man, Ecco, Sonic Adventure, Tech Romancer, Phantasy Star Online Ver. 2), and 25 games booted from the BIOS without input, among them NAOMI, NAOMI 2 (Virtua Fighter 4) and
Atomiswave. Threaded rendering off; `main` with the hash fix below against `x10-pixh2` (the changes that can touch a pixel)
and against `x10-cand2` (everything).

- By input: 46,205 and 46,627 different frames drawn from the same input in both, all the same picture. The one pair
  each that `hashcmp.py` calls different, in Virtua Tennis 2, is an input that comes back with another picture after
  `main`'s run had ended; the 3,028 frames both drew are the same one by one.
- In drawing order: 25 of the 34 scenes are the same frame by frame. Ikaruga and Rez are too, once `main` runs with
  the save that the first run had made on the VMU (`picture-check.txt`, at the end). Ecco, Looney Tunes, Jet Set Radio, Dead
  or Alive 2 Millennium, Virtua Striker 2 and Capcom vs. SNK leave the same path at some point and then differ in
  animation; Ecco does that between two runs of `main` as well. Virtua Fighter 3tb has one frame that differs in order,
  drawn from a different input.

The check itself had a fault, fixed here: a frame's input hash took in the palette hash of textures that have no
palette, which the core never sets. Two builds whose texture class differs, as upstream's merge makes it, then paired
no frame at all, and "0 differ" over 0 pairs looks like a pass.

## The review

agy (Gemini) read the diff against the source; each finding was then checked by hand. Four were real and are fixed in
the last two code commits: a DMA over 8.3 MB asked the scheduler for more than its one second and aborted the core (a
full 8 MB of NAOMI sound RAM does; upstream's `dev` has this too); the copy at the end of a DMA read registers the
game may have changed since, and ran twice for a save state from an older core; a reset left a DMA under way armed;
and the copied texture was too short for a paletted one at the end of VRAM (Deadcast has this too). One is accepted: with
framebuffer emulation or a very wide picture the background plane may not reach the edge, and the colour clear shows
the border colour there instead of what the last frame left.

## Sound and play (`audio.txt`, `play/`)

Sound, capped as in play, recorded from a null sink: Looney Tunes (the game whose workaround the AICA change removes),
Ecco, SA2, Spider-Man and Dolphin Blue. Level and balance are within 0.1 and 0.2 dB of `main`'s; dropouts and clicks are as
far from `main` as a second run of `main` is. SA2's loudness curve is a little less alike (0.93 against 0.98).

Played from boot by an input loop, capped: Looney Tunes to its name entry and Marvel vs. Capcom 2 to its character
select look right on both. No match was reached in Marvel vs. Capcom 2, so row 24's wrong tiles were not seen on either core.

Sega Rally 2 (`sega-rally-2.txt`) found the one that breaks: with GetTickCount left to the Windows CE kernel the
game stays at its "Powered by Windows CE" screen and never draws. Each change was then booted alone: that commit alone
does it, the others and `main` go on. It went in Deadcast to cure a hang in this same game after loading, which did
not show here; why it fails here was not looked into. The savestate and picture checks missed it because they start in
the race.

## The trained core (`trained-core.txt`)

The profile was trained on `0081b97c`, the commit Flycastrophe-pak pins, with the same seven runs as 0.4.0's (354 files, no
mismatch warnings, the usual 71 missing-profile ones). Three clean builds on one Mac give core `ade598f4`.

| Uncapped, means of 3 rounds | 0.4.0 as released | This code, no profile | This code, trained |
| --- | ---: | ---: | ---: |
| Crazy Taxi | 132.6% | 138.8% | **143.0%** (+7.8%) |
| SA2 | 175.8% | 183.0% | **188.0%** (+6.9%) |
| Sega Rally 2's race | 163.9% | 166.8% | 166.0% (+1.3%) |

The last row is within the rounds' spread. Capped, Crazy Taxi and SA2 hold full speed as before, Sega Rally 2 boots and
draws, and Virtua Fighter 4 (NAOMI 2), which no version runs at full speed, averages 94.7% over its first minute against 0.4.0's 89.3%.

## Not checked

CDI images (row 25's reason), the 2K sports games and Omikron (upstream's reasons for the AICA change: no disc here),
another unit, the RG DS Plus, long play, battery life, a match in Marvel vs. Capcom 2, and a frame comparison of the
trained core.

## Files

`cores.sha256`: the cores measured. `x10-main`, `-up`, `-clr`, `-aica`, `-dc`: `main` and one candidate each; `-all2`
all of them; `-mainh` and `-pixh2` `main` and the changes that can touch a pixel, both with the hash fix; `-cand2`
everything after the review's fixes; `-tick` and `-gd` rows 26 and 25 alone; `-cand3` the code as it goes in: `-cand2`
without GetTickCount.
