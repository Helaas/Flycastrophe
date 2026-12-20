#!/usr/bin/env bash
# Games played from boot by an input loop, capped, at full clock: a screenshot at the end and the speed.  playcheck.sh OUTDIR arm ...
. "$(dirname "$0")/lib.sh"
OUT=$1; shift; mkdir -p "$OUT"; R=$D/roms
SC=( "sr2boot|Sega Rally 2 (USA).chd|90|drive-sr2.txt" "mvc2|Marvel vs. Capcom 2 (USA).chd|110|drive-boot.txt" "looney|Looney Tunes - Space Race (USA) (En,Fr,Es).chd|100|drive-boot.txt" )
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
for a in "$@"; do send_core fcr-$a || exit 1; done; send "$B/drive-sr2.txt" $D/drive-sr2.txt
mkdir /tmp/fcr10.lock || { echo "another bench holds the unit (bench/stop.sh)"; exit 1; }; trap "restore_unit; rmdir /tmp/fcr10.lock" EXIT; setup_unit
for e in "${SC[@]}"; do IFS='|' read -r n rom secs drive <<<"$e"; [ -n "${ONLY:-}" ] && case " $ONLY " in *" $n "*) ;; *) continue ;; esac; for a in "$@"; do
  r=$(sh_ "SHOT=1 COOL_MC=60000 DRIVE=$drive $D/run-on-device.sh fcr-${a}_libretro.so '$R/$rom' - ${SECS:-$secs} opts/mt-640x480-off.cfg 1" | tr '\n' ' ')
  fetch $D/last.log "$OUT/$n-$a.log"; sh_ "cat $D/screenshots/*.png" > "$OUT/$n-$a.png"; echo "$(date +%T) $n $a $r"
done; done; echo PLAYCHECK DONE
