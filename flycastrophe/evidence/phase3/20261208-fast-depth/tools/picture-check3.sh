#!/usr/bin/env bash
# The scenes that differed with depth from the vertex, on base and on the float-depth mode (FCR_X_FASTDEPTH=3)
# of fcr-nodo3, threaded rendering off, frames dumped by input hash and compared.
#   [ONLY="name name"] [NEWENV="FCR_X_FASTDEPTH=3"] [TAG=d3] picture-check3.sh
B=/Volumes/Storage/UMRK/tmp/dc-core-bench
E=/Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208
P=/Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3
mkdir -p /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3
export ADB_SERIAL="${ADB_SERIAL:?the adb serial of the Miniloong Pocket 1}" BENCH_HOST=$B
adb_() { adb -s $ADB_SERIAL "$@"; }
L=/media/sdcard1/Roms/DC; U=/mnt/sdcard/Roms/DC
NEWENV="${NEWENV:-FCR_X_FASTDEPTH=3}"; TAG="${TAG:-d3}"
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
 "ikaruga|$U/Ikaruga.chd||45"
 "toycommander|$U/Toy Commander.chd||45"
 "techromancer|$U/Tech Romancer.chd||45"
 "projectjustice|$U/Project Justice.chd||45"
 "dynamitecop|$U/Dynamite Cop!.chd||45"
 "mvc2|$U/Marvel vs. Capcom 2.chd||45"
 "rez|$U/Rez.chd||45"
 "powerstone|$U/Power Stone.chd||45"
 "grandia2|$U/Grandia II.chd||45"
)
if [ -n "${ONLY:-}" ]; then sel=(); for s in "${SCENES[@]}"; do case " $ONLY " in *" ${s%%|*} "*) sel+=("$s");; esac; done; SCENES=("${sel[@]}"); fi
for entry in "${SCENES[@]}"; do
  IFS='|' read -r name rom state secs <<<"$entry"
  for run in "base|" "$TAG|$NEWENV"; do
    label=${run%%|*}; env=${run#*|}
    adb_ shell "rm -rf /userdata/dc-core-bench/dump; mkdir -p /userdata/dc-core-bench/dump" </dev/null
    OUT=$P SECS=$secs GAMES="" DISCS="$name|$rom|$state" bash $E/perf-run-gpu.sh "$label|fcr-nodo3|FLYCASTROPHE_GLHASH=1 FCR_X_DUMPDIR=/userdata/dc-core-bench/dump FCR_X_DUMPMOD=${MOD:-41} $env" </dev/null 2>&1 | grep -v pushed
    if [ "$label" = base ]; then
      rm -rf /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3/dump-base
      adb_ pull /userdata/dc-core-bench/dump /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3/dump-base </dev/null >/dev/null 2>&1
    else
      rm -rf /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3/dump-new
      adb_ pull /userdata/dc-core-bench/dump /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/picture3/dump-new </dev/null >/dev/null 2>&1
    fi
  done
  adb_ shell "rm -rf /userdata/dc-core-bench/dump" </dev/null
  echo "$name $TAG: hashes: $(python3 -I $B/flycastrophe/hashcmp.py $P/$name-base-r1.log $P/$name-$TAG-r1.log | tail -1)"
  echo "$name $TAG: dumps: $(python3 -I $E/framediff.py $P/dump-base $P/dump-new $P/$name-$TAG-worst.png)"
done 2>&1 | tee -a $P/picture-check-$TAG.txt
echo PICTURE DONE
