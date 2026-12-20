#!/usr/bin/env bash
# Speed of several cores on Xylem, uncapped: rounds interleave the arms, every second round in reverse order (a later
# run is warmer). Nothing else may run on the unit.  speed.sh OUTDIR ROUNDS SECS OPTIONS "scene ..." arm ...
. "$(dirname "$0")/lib.sh"
OUT=$1 ROUNDS=$2 SECS=$3 OPTS=$4 SCENES=$5; shift 5; ARMS=("$@"); mkdir -p "$OUT"; R=$D/roms
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
for a in "${ARMS[@]}"; do send_core fcr-$a || { echo "upload of $a failed"; exit 1; }; done
mkdir /tmp/fcr10.lock || { echo "another bench holds the unit (bench/stop.sh)"; exit 1; }; trap "restore_unit; rmdir /tmp/fcr10.lock" EXIT; setup_unit
for r in $(seq 1 $ROUNDS); do
  order=("${ARMS[@]}"); if [ $((r % 2)) = 0 ]; then order=(); for a in "${ARMS[@]}"; do order=("$a" "${order[@]}"); done; fi
  for s in $SCENES; do
    case $s in ct) rom="Crazy Taxi (USA).chd" st=upstream-crazy-taxi.state ;; sa2) rom="Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd" st=upstream-sa2.state ;;
      sr2) rom="Sega Rally 2 (USA).chd" st=sr2-race.state ;; mvc2) rom="Marvel vs. Capcom 2 (USA).chd" st=- ;; *) echo "unknown scene $s"; exit 1 ;; esac
    for a in "${order[@]}"; do
      k=$s-${a//-/_}-r$r
      sh_ "COOL_MC=${COOL_MC:-50000} ${FCR_CPU:+FCR_CPU=$FCR_CPU} ${FCR_GPU:+FCR_GPU=$FCR_GPU} ${DRIVE:+DRIVE=$DRIVE} $D/run-on-device.sh fcr-${a}_libretro.so '$R/$rom' '$st' $SECS $OPTS ${CAPPED:-0}" > "$OUT/$k.meta"
      fetch $D/last.log "$OUT/$k.log"; echo "$(date +%T) $k $(tr '\n' ' ' < "$OUT/$k.meta")"
    done
  done
done
python3 -I "$B/speedsum.py" "$OUT" | tee "$OUT/summary.txt"; echo SPEED DONE
