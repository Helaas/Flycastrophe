#!/usr/bin/env bash
# The same picture from two cores on Xylem: BASE and NEW play each scene with threaded rendering off and frame
# hashes on; hashcmp.py pairs frames by what they were drawn from. Frames that differ: BASE again as a control.
#   picture3.sh OUTDIR BASE NEW CAND [ONLY="name ..."]: CAND also has the changes that move emulated time, so fewer of its frames pair
. "$(dirname "$0")/lib.sh"
OUT=$1 BASE=$2 NEW=$3 CAND=$4; mkdir -p "$OUT"; R=$D/roms; HC="$B/../flycastrophe/hashcmp.py"
SCENES=( # name|rom|state or -|seconds
"ct-play|Crazy Taxi (USA).chd|upstream-crazy-taxi.state|20"
"sa2-play|Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|upstream-sa2.state|20"
"sa2-intro|Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|sa2-hero-intro.state|40"
"sr2-race|Sega Rally 2 (USA).chd|sr2-race.state|20"
"spiderman|Spider-Man (USA).chd|2191-24507012-Spider_Man__USA_.state.raw.state|20"
"ecco|Ecco the Dolphin - Defender of the Future (USA) (En,Fr,De,Es).chd|1610-16739623-Ecco_the_Dolphin___Defender_of_the_Future__USA___En_Fr_De_Es_.state.raw.state|20"
"sonicadv|Sonic Adventure (USA) (En,Ja,Fr,De,Es) (Rev A).chd|1600-16664186-Sonic_Adventure__USA___En_Ja_Fr_De_Es___Rev_A_.state3.raw.state|20"
"doa2|Dead or Alive 2 (USA).chd|-|40"
"powerstone|Power Stone (USA).chd|-|40"
"looney|Looney Tunes - Space Race (USA) (En,Fr,Es).chd|-|60"
"mvc2|Marvel vs. Capcom 2 (USA).chd|-|60"
"soulcalibur|Soulcalibur (Europe) (En,Fr,De,Es).chd|-|40"
"powerstone2|Power Stone 2 (Europe).chd|-|40"
"virtuatennis2|Virtua Tennis 2 - Sega Professional Tennis (Europe) (En,Fr,De,Es).chd|-|40"
"jetsetradio|Jet Set Radio (Europe) (En,Fr,De,Es).chd|-|40"
"crazytaxi2|Crazy Taxi 2 (USA).chd|-|40"
"rayman2|Rayman 2 - The Great Escape (USA) (En,Fr,De,Es,It).chd|-|40"
"ikaruga|Ikaruga (Japan).chd|-|40"
"toycommander|Toy Commander (USA) (En,Fr,De,Es).chd|-|40"
"techromancer|Tech Romancer (USA).chd|1610-17165646-Tech_Romancer.state.raw.state|20"
"projectjustice|Project Justice (USA).chd|-|40"
"dynamitecop|Dynamite Cop! (USA).chd|-|40"
"rez|Rez (Europe) (En,Ja,Fr,De,Es,It).chd|-|40"
"grandia2|Grandia II (USA).chd|-|40"
"daytona|Daytona USA 2001 (Europe) (En,Fr,De,Es).chd|-|40"
"vf3tb|Virtua Fighter 3tb (USA).chd|-|40"
"pso2|Phantasy Star Online Ver. 2 (USA) (En,Ja,Fr,De,Es).chd|1684-17340776-Phantasy_Star_Online_Ver._2__USA___En_Ja_Fr_De_Es_.state.raw.state|20"
"doa2m|doa2m.zip|-|40" "vs2_2k|vs2_2k.zip|-|40" "capsnk|capsnk.zip|-|40" "vf4cart|vf4cart.zip|-|60"
"dolphin|dolphin.zip|-|40" "fotns|fotns.zip|-|40" "mslug6|mslug6.zip|-|40" )
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
send_core fcr-$BASE && send_core fcr-$NEW && send_core fcr-$CAND || { echo "core upload failed"; exit 1; }
mkdir /tmp/fcr10.lock || { echo "another bench holds the unit (bench/stop.sh)"; exit 1; }; trap "restore_unit; rmdir /tmp/fcr10.lock" EXIT; setup_unit
one() { # label core ; uses name rom state secs
  local r; r=$(sh_ "FLYCASTROPHE_GLHASH=1 COOL_MC=62000 SHOT=$([ $1 = cand ] && echo 1) $D/run-on-device.sh fcr-$2_libretro.so '$R/$rom' '$state' $secs opts/st-640x480-off.cfg 0" | tr '\n' ' ')
  case "$r" in *result=*) ;; *) echo "$name $1: the unit does not answer, stopping"; kill -TERM $$; exit 1 ;; esac; fetch $D/last.log "$OUT/$name-$1.log"; sh_ "cat $D/screenshots/*.png 2>/dev/null" > "$OUT/$name-$1.png"
  case "$r" in *result=ok*) ;; *) echo "$name $1: $r" ;; esac; }
for e in "${SCENES[@]}"; do IFS='|' read -r name rom state secs <<<"$e"
  [ -n "${ONLY:-}" ] && case " $ONLY " in *" $name "*) ;; *) continue ;; esac
  for i in $(seq 1 120); do [ "$(sh_ "stat -c %s '$R/$rom' 2>/dev/null")" = "$(cat "$B/sizes/$rom")" ] && break; sleep 15; done
  one base $BASE; one new $NEW; one cand $CAND
  res=$(python3 -I "$HC" "$OUT/$name-base.log" "$OUT/$name-new.log" | tail -1)
  case "$res" in *" 0 differ") ;; *) SHOT= one control $BASE; res=$(python3 -I "$HC" "$OUT/$name-base.log" "$OUT/$name-new.log" "$OUT/$name-control.log" | tail -1) ;; esac
  bad=$(grep -hcE 'Fatal|Verify Failed|terminate called|GL error|SIGSEGV' "$OUT/$name-new.log")
  echo "$(date +%T) $name: $res; errors $bad | cand: $(python3 -I "$HC" "$OUT/$name-base.log" "$OUT/$name-cand.log" | tail -1); errors $(grep -hcE 'Fatal|Verify Failed|terminate called|GL error|SIGSEGV' "$OUT/$name-cand.log")"
done 2>&1 | tee -a "$OUT/picture.txt"
echo PICTURE DONE
