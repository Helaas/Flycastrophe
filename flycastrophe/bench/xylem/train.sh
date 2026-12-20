#!/usr/bin/env bash
# PGO training on Xylem: the instrumented core (Flycastrophe-pak PGO=generate) in Leaf's RetroArch, capped as in play,
# the bench's input loops, quit through the command port after each run so libgcov writes (and merges) its counters.
# Crazy Taxi, Sonic Adventure 2 and Sega Rally 2, the bench scenes, stay out.   train.sh OUTDIR ARM
. "$(dirname "$0")/lib.sh"
OUT=$1 ARM=$2; mkdir -p "$OUT"; R=$D/roms; G=$D/gcda
RUNS=( # label|rom|state or -|seconds|input loop
"spiderman-0|Spider-Man (USA).chd|2191-24507012-Spider_Man__USA_.state.raw.state|60|drive-generic.txt"
"spiderman-1|Spider-Man (USA).chd|2191-24507012-Spider_Man__USA__1.state.raw.state|60|drive-generic.txt"
"spiderman-2|Spider-Man (USA).chd|2191-24507012-Spider_Man__USA__2.state.raw.state|60|drive-generic.txt"
"ecco|Ecco the Dolphin - Defender of the Future (USA) (En,Fr,De,Es).chd|1610-16739623-Ecco_the_Dolphin___Defender_of_the_Future__USA___En_Fr_De_Es_.state.raw.state|60|drive-generic.txt"
"sonic|Sonic Adventure (USA) (En,Ja,Fr,De,Es) (Rev A).chd|1600-16664186-Sonic_Adventure__USA___En_Ja_Fr_De_Es___Rev_A_.state3.raw.state|60|drive-generic.txt"
"doa2-boot|Dead or Alive 2 (USA).chd|-|90|drive-boot.txt"
"powerstone-boot|Power Stone (USA).chd|-|90|drive-boot.txt"
)
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
send_core fcr-$ARM || exit 1; send "$B/opts-train.cfg" $D/opts/train.cfg
mkdir /tmp/fcr10.lock || { echo "another bench holds the unit (bench/stop.sh)"; exit 1; }; trap "restore_unit; rmdir /tmp/fcr10.lock" EXIT; setup_unit; sh_ "rm -rf $G; mkdir -p $G"
for e in "${RUNS[@]}"; do IFS='|' read -r l rom st secs drive <<<"$e"
  r=$(sh_ "SHOT=1 COOL_MC=60000 DRIVE=$drive $D/run-on-device.sh fcr-${ARM}_libretro.so '$R/$rom' '$st' $secs opts/train.cfg 1 GCOV_PREFIX=$G GCOV_PREFIX_STRIP=2" | tr '\n' ' ')
  fetch $D/last.log "$OUT/$l.log"; sh_ "cat $D/screenshots/*.png" > "$OUT/$l.png"
  echo "$(date +%T) $l: $r $(sh_ "ls $G | wc -l") .gcda"
done
rm -rf "$OUT/gcda"; ssh "${SSHO[@]}" root@$UNIT "tar -C $D -cf - gcda" </dev/null | tar -xf - -C "$OUT"
echo "pulled $(ls "$OUT/gcda" | wc -l) files"; sh_ "rm -rf $G"; echo TRAIN DONE
