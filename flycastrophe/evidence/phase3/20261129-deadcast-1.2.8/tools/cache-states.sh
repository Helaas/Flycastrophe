#!/usr/bin/env bash
# cache-states.sh OUT ARM "name|rom|state" ...: for each game, three runs from its state keeping the .blocks list;
# the third saves and loads a state six times in play. Shows the warm-up lines, errors and whether it still runs.
set -uo pipefail
BENCH_HOST=/Volumes/Storage/UMRK/tmp/dc-core-bench; . "$BENCH_HOST/lib-bench.sh"
OUT="$1"; ARM="$2"; shift 2; mkdir -p "$OUT"
[ -z "$(sh_ 'pidof retroarch drastic flycast mupen64plus PPSSPPSDL; true')" ] || { echo "a game is running" >&2; exit 1; }
trap 'stop_ra; resume_launcher' EXIT
pause_launcher
sh_ "rm -f '$DEV_DIR/saves/'*.blocks; true" >/dev/null
for g in "$@"; do IFS='|' read -r name rom state <<<"$g"; b="$(state_basename "$rom")"
 for run in 1 2 3; do
  prepare_device "$ARM" >/dev/null </dev/null; sh_ "rm -f '$DEV_DIR/states/'*; true" >/dev/null
  adb_ push "$state" "$DEV_DIR/states/$b.state.auto" >/dev/null </dev/null; write_ra_cfg 1
  sh_ "echo 'input_player2_joypad_index = \"7\"' >> '$DEV_DIR/retroarch.cfg'" >/dev/null
  EXTRA_ENV="export FLYCASTROPHE_PERF=1"; start_ra "$ARM" "$rom" </dev/null || { echo "$name run $run: start failed"; continue; }
  sleep 12
  if [ $run = 3 ]; then ra_cmd "raw-send SAVE_STATE" >/dev/null; sleep 3; for i in 1 2 3 4 5 6; do ra_cmd "raw-send LOAD_STATE" >/dev/null; sleep 3; done; screenshot "$OUT/$name-run3.png" >/dev/null 2>&1; fi
  alive="$(sh_ 'pidof retroarch; true')"
  ra_cmd "raw-send QUIT" >/dev/null; ra_cmd "raw-send QUIT" >/dev/null
  sh_ "for i in \$(seq 1 100); do pidof retroarch >/dev/null || break; sleep 0.1; done; true"
  adb_ exec-out cat "$DEV_DIR/retroarch.log" > "$OUT/$name-run$run.log" </dev/null
  echo "$name run $run alive=${alive:-NO}: $(grep -hoE 'Deadcast: [0-9]+ blocks.*' "$OUT/$name-run$run.log" | tr '\n' ';') errors $(grep -hcE 'Fatal|Verify|terminate|SIGSEGV' "$OUT/$name-run$run.log")"
 done; done
