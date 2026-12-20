# Xylem bench scripts

Host-side and device-side bench scripts for a Miniloong Pocket 1 running Xylem over SSH.

## Scripts

| File | Use |
| --- | --- |
| `lib.sh` | SSH helpers, SHA-256 core upload, running-game check, launcher pause and governor control. |
| `run-on-device.sh` | Runs on the unit: cools the SoC, sets clocks, runs RetroArch, records throttling and GPU busy %, quits over the command port. |
| `stage.sh` | Stages scripts, option files, `rapad`, input loops, BIOS files and savestates onto the unit. |
| `speed.sh`, `speedsum.py` | Uncapped timed runs across arms and scenes; summarises speed, fps, CPU and GPU ms/frame. |
| `picture3.sh` | Frame-hash checks for `BASE`, `NEW` and `CAND` via `../flycastrophe/hashcmp.py`, with a `BASE` control run when frames differ. |
| `seqcmp.py` | Aligns two deterministic frame-hash logs in draw order and counts differing frames. |
| `audio.sh`, `audiocmp.py` | Capped runs recorded from a PulseAudio null sink (48 kHz s16 stereo); compares level, balance, dropouts, clicks and the loudness curve, with a second run of the first core as the yardstick. |
| `batch.sh`, `batch-on-device.sh` | A list of runs played on the unit one after another, detached, and fetched once at the end, so a USB network that drops out only delays the fetch. |
| `playcheck.sh`, `drive-sr2.txt`, `drive-boot.txt` | Capped full-clock boot runs driven by input loops, saving logs and end screenshots. |
| `train.sh`, `train-batch.sh`, `opts-train.cfg` | PGO training runs with an instrumented core, pulling merged `.gcda` files back. |
| `stop.sh` | Stops host and device bench processes, restores governors and launcher, removes the lock. |

## Environment variables

- `FCR_UNIT`: address of the MLP1 (required).
- `FCR_SSH_KEY`: SSH private key path (required).
- `FCR_KNOWN_HOSTS`: SSH known-hosts file (default `$HOME/.ssh/known_hosts`).
- `FCR_CORES`: folder of `fcr-<arm>_libretro.so` files (required when uploading cores).
- `FCR_BIOS`, `FCR_STATES`: folders of BIOS files and savestates for `stage.sh`.
- `FCR_CPU`, `FCR_GPU`: CPU (kHz) and GPU (Hz) max clock pins for timed runs.
- `COOL_MC`, `CAPPED`, `DRIVE`, `ONLY`, `SECS`: optional per-run overrides.

## Rules

- A unit throttles from 70 C, which uncapped full-clock runs reach within about 15 s. Timed runs pin
  `FCR_CPU=1416000` and `FCR_GPU=600000000`, and `speedsum.py` rejects any run that throttled.
- Order is reversed every second round.
- Picture checks need threaded rendering off and pair frames by input hash. 0 frames in common is not
  a pass.
- Boot Windows CE games (Sega Rally 2) from the BIOS too: a savestate in the race doesn't see a hang at startup.
- A game's save on the VMU changes what it shows: the first run of a game makes one, so give every run the same start.
- Check that no game runs on the unit first.
- ROMs, BIOS files and save states never go into the repository.
