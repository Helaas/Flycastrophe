#!/usr/bin/env bash
# rewind-run.sh OUT "label|arm" ... : SR2, Armada, SA2 from their states with rewind on: 10 s, 4 s of REWIND commands, 8 s
set -uo pipefail
BENCH_HOST=/Volumes/Storage/UMRK/tmp/dc-core-bench; . "$BENCH_HOST/lib-bench.sh"
OUT="$1"; shift; mkdir -p "$OUT"; [ -z "$(sh_ 'pidof retroarch drastic flycast mupen64plus PPSSPPSDL; true')" ] || exit 1
trap 'stop_ra; resume_launcher' EXIT; pause_launcher; D="$LEAF_SD/Roms/DC"; S=$BENCH_HOST/states
for g in "sr2|$D/Sega Rally 2 (USA).chd|$S/sr2-race.state" "armada|$D/Armada (USA).chd|$S/armada-base.state" "sa2|$D/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$S/upstream-sa2.state"; do IFS='|' read -r name rom state <<<"$g"; case " ${ONLY:-sr2 armada sa2} " in *" $name "*) ;; *) continue;; esac; b="$(state_basename "$rom")"
for spec in "$@"; do IFS='|' read -r label arm <<<"$spec"; prepare_device "$arm" >/dev/null </dev/null
 sh_ "rm -f '$DEV_DIR/states/'* '$DEV_DIR/saves/'*.blocks; true" >/dev/null </dev/null; adb_ push "$state" "$DEV_DIR/states/$b.state.auto" >/dev/null </dev/null; write_ra_cfg 1
 sh_ "printf 'input_player2_joypad_index = \"7\"\nrewind_enable = \"true\"\nrewind_buffer_size = \"209715200\"\nrewind_granularity = \"1\"\n' >> '$DEV_DIR/retroarch.cfg'" >/dev/null </dev/null
 EXTRA_ENV="export FLYCASTROPHE_PERF=1"; start_ra "$arm" "$rom" </dev/null || { echo "$name $label start failed"; continue; }
 sleep 10; sh_ "for i in \$(seq 1 60); do '$RA_CTL' --timeout-ms 200 --port $CMD_PORT raw-send REWIND >/dev/null 2>&1; done; true" >/dev/null </dev/null; sleep 8
 screenshot "$OUT/$name-$label.png" >/dev/null 2>&1; alive="$(sh_ 'pidof retroarch; true')"; ra_cmd "raw-send QUIT" >/dev/null </dev/null; ra_cmd "raw-send QUIT" >/dev/null </dev/null
 r="$(sh_ 'for i in $(seq 1 100); do pidof retroarch >/dev/null || { echo gone; break; }; sleep 0.1; done')"
 adb_ exec-out cat "$DEV_DIR/retroarch.log" > "$OUT/$name-$label.log" </dev/null
 echo "$name $label alive=${alive:-NO} exit=${r:-HANG} errors=$(grep -cE 'SIGSEGV|Fatal|Verify|terminate' "$OUT/$name-$label.log") warms=$(grep -c 'compiled ahead' "$OUT/$name-$label.log") rewind: $(grep -iE 'rewind' "$OUT/$name-$label.log" | head -2 | cut -c1-80 | tr '\n' ';') speed $(grep 'Flycastrophe perf' "$OUT/$name-$label.log" | sed -E 's/.*vblank +[0-9.]+\/s +([0-9.]+)%.*/\1/' | tr '\n' ' ')"
done; done
