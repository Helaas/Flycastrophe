#!/usr/bin/env bash
# The same scenes on the three depth modes of fcr-nodo2, threaded rendering off, frames dumped by input hash and compared.
B=/Volumes/Storage/UMRK/tmp/dc-core-bench; E=$B/evidence/fcr-nodosumi-20261208; P=$E/picture; mkdir -p $P
export ADB_SERIAL="${ADB_SERIAL:?the adb serial of the Miniloong Pocket 1}" BENCH_HOST=$B
adb_() { adb -s $ADB_SERIAL "$@"; }
D=/userdata/dc-core-bench; L=/media/sdcard1/Roms/DC; U=/mnt/sdcard/Roms/DC
sed 's/^reicast_threaded_rendering = .*/reicast_threaded_rendering = "disabled"/' $B/core-options.cfg > $E/core-options-st.cfg
export CORE_OPTIONS=$E/core-options-st.cfg
# name|rom|state|seconds
SCENES=(
 "ct-play|$L/Crazy Taxi (USA).chd|$B/states/upstream-crazy-taxi.state|20"
 "sa2-play|$L/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$B/states/upstream-sa2.state|20"
 "sr2-race|$L/Sega Rally 2 (USA).chd|$B/states/sr2-race.state|20"
 "soulcalibur|$U/SoulCalibur.chd||45"
 "sonicadventure|$U/Sonic Adventure.chd||45"
 "powerstone2|$U/Power Stone 2.chd||45"
 "virtuatennis2|$U/Virtua Tennis 2.chd||45"
 "jetgrind|$U/Jet Grind Radio.chd||45"
 "crazytaxi2|$U/Crazy Taxi 2.chd||45"
 "msr|$U/Metropolis Street Racer.chd||45"
 "rayman2|$U/Rayman 2 - The Great Escape.chd||45"
)
[ -n "${ONLY:-}" ] && { sel=(); for s in "${SCENES[@]}"; do case " $ONLY " in *" ${s%%|*} "*) sel+=("$s");; esac; done; SCENES=("${sel[@]}"); }
for entry in "${SCENES[@]}"; do
  IFS='|' read -r name rom state secs <<<"$entry"
  for run in "base|" "d1|FCR_X_FASTDEPTH=1" "d2|FCR_X_FASTDEPTH=2"; do
    label=${run%%|*}; env=${run#*|}
    adb_ shell "rm -rf $D/dump; mkdir -p $D/dump" </dev/null
    OUT=$P SECS=$secs GAMES="" DISCS="$name|$rom|$state" bash $E/perf-run-gpu.sh "$label|fcr-nodo2|FLYCASTROPHE_GLHASH=1 FCR_X_DUMPDIR=$D/dump FCR_X_DUMPMOD=${MOD:-41} $env" </dev/null 2>&1 | grep -v pushed
    rm -rf $P/$name-$label; adb_ pull -q $D/dump $P/$name-$label </dev/null >/dev/null 2>&1 || adb_ pull $D/dump $P/$name-$label </dev/null >/dev/null 2>&1
  done
  adb_ shell "rm -rf $D/dump" </dev/null
  for m in d1 d2; do
    echo "$name $m: hashes: $(python3 -I $B/flycastrophe/hashcmp.py $P/$name-base-r1.log $P/$name-$m-r1.log | tail -1)"
    echo "$name $m: dumps: $(python3 -I $E/framediff.py $P/$name-base $P/$name-$m $P/$name-$m-worst.png)"
  done
  rm -rf $P/$name-base $P/$name-d1 $P/$name-d2
done 2>&1 | tee -a $P/picture-check.txt
echo PICTURE DONE
