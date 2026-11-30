#!/usr/bin/env bash
# sr2-state.sh OUT ARM: boots Sega Rally 2 to the Desert race's start, saves a state there
set -uo pipefail
BENCH_HOST=/Volumes/Storage/UMRK/tmp/dc-core-bench
. "$BENCH_HOST/lib-bench.sh"
OUT="$1"; ARM="$2"; mkdir -p "$OUT"
[ -z "$(sh_ 'pidof retroarch drastic flycast mupen64plus PPSSPPSDL; true')" ] || { echo "a game is running" >&2; exit 1; }
trap 'stop_ra; resume_launcher' EXIT
prepare_device "$ARM" >/dev/null || exit 1
pause_launcher
rom="$LEAF_SD/Roms/DC/Sega Rally 2 (USA).chd"
sh_ "rm -f '$DEV_DIR/states/'* '$DEV_DIR/saves/'*.blocks; true" >/dev/null
write_ra_cfg 0
sh_ "echo 'input_player2_joypad_index = \"7\"' >> '$DEV_DIR/retroarch.cfg'" >/dev/null
EXTRA_ENV="export FLYCASTROPHE_PERF=1"
start_ra "$ARM" "$rom" || exit 1
sleep 30
i=0
shot() { screenshot "$OUT/sr2-$1.png" >/dev/null 2>&1; }
shot boot
for k in START START A A A A A A; do press --hold 150 $k; sleep 6; i=$((i+1)); shot "step$i-$k"; done
sleep 12; shot race
ra_cmd "raw-send SAVE_STATE" >/dev/null; sleep 5
sh_ "ls -la '$DEV_DIR/states'"
