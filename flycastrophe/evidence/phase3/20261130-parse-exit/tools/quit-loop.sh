#!/usr/bin/env bash
# quit-loop.sh OUT N "label|arm|ENV" ... : N quits per arm, SA2 and Armada alternating from their states; counts crashes,
# hangs (still running 10 s after QUIT) and saved block lists. TOGGLE=1: a fullscreen toggle (video driver restart) first.
set -uo pipefail
BENCH_HOST=/Volumes/Storage/UMRK/tmp/dc-core-bench; . "$BENCH_HOST/lib-bench.sh"
OUT="$1"; N="$2"; shift 2; mkdir -p "$OUT"
[ -z "$(sh_ 'pidof retroarch drastic flycast mupen64plus PPSSPPSDL; true')" ] || { echo "a game is running" >&2; exit 1; }
trap 'stop_ra; resume_launcher' EXIT
pause_launcher; D="$LEAF_SD/Roms/DC"
G=("sa2|$D/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$BENCH_HOST/states/upstream-sa2.state" "armada|$D/Armada (USA).chd|$BENCH_HOST/states/armada-base.state")
for spec in "$@"; do IFS='|' read -r label arm env <<<"$spec"; crash=0; hang=0; saved=0; ran=0; d=0
 prepare_device "$arm" >/dev/null </dev/null || exit 1
 for i in $(seq 1 "$N"); do IFS='|' read -r name rom state <<<"${G[$((i%2))]}"; b="$(state_basename "$rom")"
  sh_ "rm -f '$DEV_DIR/states/'* '$DEV_DIR/saves/'*.blocks; true" >/dev/null </dev/null
  adb_ push "$state" "$DEV_DIR/states/$b.state.auto" >/dev/null </dev/null; write_ra_cfg 1
  sh_ "echo 'input_player2_joypad_index = \"7\"' >> '$DEV_DIR/retroarch.cfg'; sed -i -e 's/^video_vsync = .*/video_vsync = \"false\"/' -e 's/^audio_sync = .*/audio_sync = \"false\"/' '$DEV_DIR/retroarch.cfg'" >/dev/null </dev/null
  EXTRA_ENV="export FLYCASTROPHE_PERF=1 $env"; start_ra "$arm" "$rom" </dev/null || { echo "$label $i: start failed"; continue; }
  sleep 4; extra=""
  if [ "${TOGGLE:-0}" = 1 ]; then ra_cmd "raw-send FULLSCREEN_TOGGLE" >/dev/null; sleep 4
   extra="after toggle: parse thread $(sh_ 'cat /proc/$(pidof retroarch)/task/*/comm 2>/dev/null' | grep -c deadcast-parse), $(sh_ "grep 'Flycastrophe perf' '$DEV_DIR/retroarch.log' | tail -1" | sed -E 's/.*vblank +[0-9.]+\/s +([0-9.]+%).*rendered +([0-9.]+).*/speed \1 rendered \2/')"; fi
  ran=$((ran+1)); t0=$(date +%s)
  ra_cmd "raw-send QUIT" >/dev/null </dev/null; ra_cmd "raw-send QUIT" >/dev/null </dev/null
  r="$(sh_ 'for i in $(seq 1 100); do pidof retroarch >/dev/null || { echo gone; break; }; sleep 0.1; done')"
  [ "$r" = gone ] || { hang=$((hang+1)); echo "$label $i $name HANG"; }
  adb_ exec-out cat "$DEV_DIR/retroarch.log" > "$OUT/last.log" </dev/null
  c=$(grep -cE 'SIGSEGV @|Fatal error|terminate called' "$OUT/last.log"); s=$(grep -c 'blocks kept' "$OUT/last.log"); d=$(grep -c 'test: delay' "$OUT/last.log")
  [ "$c" -gt 0 ] && { crash=$((crash+1)); cp "$OUT/last.log" "$OUT/$label-$i-$name-crash.log"; }
  [ "$s" -gt 0 ] && saved=$((saved+1)); [ "$r" = gone ] || { cp "$OUT/last.log" "$OUT/$label-$i-$name-hang.log"; stop_ra; }
  [ -n "$extra" ] && echo "$label $i $name $extra, crash $c"
 done
 echo "$label: $ran quits, $crash crashed, $hang hung, $saved saved the block list (delays in the last run: $d)"
done
