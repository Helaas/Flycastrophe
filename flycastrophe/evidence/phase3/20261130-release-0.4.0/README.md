# 0.4.0 release (2026-11-30)

0.4.0 is `74e60f16`: Deadcast 1.2.8's dynarec (#40), the exit fix (#41), Group Translucent Polygons on by
default (#42). One MLP1, Leaf's RetroArch.

- **Training** (`train.log`, `tools/train.sh`): the same set as 0.3.0, 354 `.gcda` files, no mismatch warnings
  and the usual 71 missing-profile warnings. Done on a local merge of the three branches (`32f65186`); its code
  is `74e60f16`'s, only `FLYCASTROPHE.md` and `flycastrophe/` differ.
- **Build:** the pak's lock has `extra_compiler_flags` now, with `-fno-stack-protector`. The core drops
  `ld-linux-aarch64.so.1` from NEEDED. Core `530c23e8`, 53,312,904 bytes; three local builds and CI agree.
- **Bench** (`bench/speed.txt`, `tools/run-rel040.sh`), uncapped, two rounds, speed; `r030` is the released 0.3.0
  core, `off` the same code as 0.4.0 without a profile:

  | | 0.3.0 | No PGO | 0.4.0 |
  | --- | ---: | ---: | ---: |
  | Sega Rally 2's race, emulated seconds 2-25 | 128.5% | 171.7% | 170.1% |
  | Armada | 125.5% | 171.6% | 174.3% |
  | SA2 | 185.6% | 212.3% | 210.8% |
  | Crazy Taxi | 157.7% | 163.2% | 165.1% |
  | NFL 2K2, emulated seconds 2-25 | 96.6% | 102.6% | 105.5% |

  The profile adds 1-3% in Armada, Crazy Taxi and NFL 2K2, nothing clear in the other two. NFL 2K2 draws about 615
  times a render instead of 830: the regroup default takes effect.
- **Quits and video restarts** (`bench/quits.txt`, `toggle.txt`): 20 and 4, none hung or crashed.
- **Boots** (`bench/boot.txt`, `boot/boot-40s.jpg`): Daytona USA 2001, Dead or Alive 2, Headhunter, NFL 2K2, Power
  Stone and Sega Rally 2 after 40 s, then quit.
- **Block lists** (`bench/oldblocks.txt`, `tools/oldblocks.sh`): 0.4.0 doesn't use a list 0.3.0 wrote and replaces
  it; 0.3.0 runs after it.
- **Install** (`pakrat-test-install.log`): over 0.3.0 through Pak Rat's local feed, as a package that still said 0.3.0.
  Core options, the DC core choice and per-game rows unchanged. Then played by hand.
- **Published:** [v0.4.0](https://github.com/Helaas/Flycastrophe-pak/releases/tag/v0.4.0) at pak `6c4ef534`, the
  unchanged zip from its CI run on `main` (`SHA256SUMS`), every packaged file identical to the local package.

Not done: Pak Rat's update to the published zip itself, a frame comparison of the trained core (a PGO core's
frames don't pair with a plain build's).
