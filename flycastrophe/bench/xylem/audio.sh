#!/usr/bin/env bash
# Sound of several cores, capped as in play, recorded from a null sink.  audio.sh OUTDIR arm[+tag] ...
. "$(dirname "$0")/lib.sh"
OUT=$1; shift; mkdir -p "$OUT"; R=$D/roms
SC=( "looney|Looney Tunes - Space Race (USA) (En,Fr,Es).chd|-|80"
"ecco|Ecco the Dolphin - Defender of the Future (USA) (En,Fr,De,Es).chd|1610-16739623-Ecco_the_Dolphin___Defender_of_the_Future__USA___En_Fr_De_Es_.state.raw.state|40"
"sa2|Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|upstream-sa2.state|30"
"spiderman|Spider-Man (USA).chd|2191-24507012-Spider_Man__USA_.state.raw.state|30" 
"dolphin|dolphin.zip|-|60" )
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
for a in "$@"; do send_core fcr-${a%%+*} || exit 1; done
mkdir /tmp/fcr10.lock || { echo "another bench holds the unit (bench/stop.sh)"; exit 1; }; trap "restore_unit; rmdir /tmp/fcr10.lock" EXIT; setup_unit
for e in "${SC[@]}"; do IFS='|' read -r n rom st secs <<<"$e"; for a in "$@"; do
  r=$(sh_ "SHOT=1 VOL=0.0 REC=$D/rec.raw COOL_MC=60000 $D/run-on-device.sh fcr-${a%%+*}_libretro.so '$R/$rom' '$st' $secs opts/mt-640x480-off.cfg 1" | tr '\n' ' ')
  fetch $D/rec.raw "$OUT/$n-$a.raw"; fetch $D/last.log "$OUT/$n-$a.log"; sh_ "cat $D/screenshots/*.png; rm -f $D/rec.raw" > "$OUT/$n-$a.png"; echo "$(date +%T) $n $a $r"
done; done; echo AUDIO DONE
