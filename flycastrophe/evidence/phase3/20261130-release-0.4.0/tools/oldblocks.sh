set -uo pipefail
BENCH_HOST=/Volumes/Storage/UMRK/tmp/dc-core-bench; . "$BENCH_HOST/lib-bench.sh"
[ -z "$(sh_ 'pidof retroarch drastic flycast mupen64plus PPSSPPSDL; true')" ] || exit 1
trap 'stop_ra; resume_launcher' EXIT; pause_launcher; D="$LEAF_SD/Roms/DC"; OUT=$BENCH_HOST/evidence/fcr-rel040-20261130/oldblocks; mkdir -p $OUT
one() { # label arm rom state
 local b; b="$(state_basename "$3")"; sh_ "rm -f '$DEV_DIR/states/'*" >/dev/null </dev/null; [ -n "$4" ] && adb_ push "$4" "$DEV_DIR/states/$b.state.auto" >/dev/null </dev/null
 write_ra_cfg 1; EXTRA_ENV="export FLYCASTROPHE_PERF=1"; start_ra "$2" "$3" </dev/null || { echo "$1 start failed"; return; }; sleep 15
 a="$(sh_ 'pidof retroarch; true')"; ra_cmd "raw-send QUIT" >/dev/null </dev/null; ra_cmd "raw-send QUIT" >/dev/null </dev/null; q="$(sh_ 'for i in $(seq 1 100); do pidof retroarch >/dev/null || { echo gone; break; }; sleep 0.1; done')"
 adb_ exec-out cat "$DEV_DIR/retroarch.log" > "$OUT/$1.log" </dev/null
 echo "$1 alive=${a:-NO} exit=${q:-HANG} errors=$(grep -cE 'SIGSEGV|Fatal|Verify|terminate' "$OUT/$1.log") blocks: $(sh_ "ls -la '$DEV_DIR/saves/' | grep blocks" </dev/null) | $(grep -iE 'compiled ahead|block list|code cache' "$OUT/$1.log" | head -3 | cut -c1-140 | tr '\n' ';')"; }
SA="$D/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd"; AR="$D/Armada (USA).chd"
for g in "sa2|$SA|$BENCH_HOST/states/upstream-sa2.state" "armada|$AR|$BENCH_HOST/states/armada-base.state"; do IFS='|' read -r n rom st <<<"$g"
 prepare_device fcr-r030 >/dev/null </dev/null; sh_ "rm -f '$DEV_DIR/saves/'*.blocks" >/dev/null </dev/null
 one $n-030-writes fcr-r030 "$rom" "$st"
 prepare_device fcr-r040 >/dev/null </dev/null
 one $n-040-reads fcr-r040 "$rom" "$st"; one $n-040-again fcr-r040 "$rom" "$st"
 prepare_device fcr-r030 >/dev/null </dev/null; one $n-030-back fcr-r030 "$rom" "$st"
done
