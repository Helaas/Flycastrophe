#!/usr/bin/env bash
# Fast Depth's picture check. Each scene runs three times with threaded rendering off and frame hashes on:
# main's core, the new core with Fast Depth off, and the new core with it on.
#   main against off: hashcmp.py, which must find no different frame (the option off, and the colour clear,
#     change no pixel)
#   off against on: the frames whose input hash is a multiple of MOD are dumped by both runs (FLYCASTROPHE_GLDUMPDIR,
#     see README) and framediff.py counts the pixels that differ
# Scenes: three savestates, and games booted from the BIOS with no input (logos, then the attract demo).
#   [ONLY="name name"] [MOD=41] fast-depth-check.sh
B=/Volumes/Storage/UMRK/tmp/dc-core-bench
E=/Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208
P=/Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check
mkdir -p /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check
export ADB_SERIAL="${ADB_SERIAL:?the adb serial of the Miniloong Pocket 1}" BENCH_HOST=$B
MAIN=fcr-main6199; NEW=fcr-fd3
adb_() { adb -s $ADB_SERIAL "$@"; }
L=/media/sdcard1/Roms/DC; U=/mnt/sdcard/Roms/DC; N=/mnt/sdcard/Roms/NAOMI; A=/mnt/sdcard/Roms/ATOMISWAVE
sed 's/^reicast_threaded_rendering = .*/reicast_threaded_rendering = "disabled"/' $B/core-options.cfg > $E/core-options-st-off.cfg
(cat $E/core-options-st-off.cfg; echo 'reicast_fcr_fast_depth = "enabled"') > $E/core-options-st-on.cfg
# the arcade BIOS, from the card's own BIOS folder
adb_ shell "mkdir -p /userdata/dc-core-bench/system/dc; for f in naomi.zip awbios.zip; do [ -f /userdata/dc-core-bench/system/dc/\$f ] || cp /media/sdcard1/BIOS/dc/\$f /userdata/dc-core-bench/system/dc/; done" </dev/null
# name|rom|state|seconds
SCENES=(
 "ct-play|$L/Crazy Taxi (USA).chd|$B/states/upstream-crazy-taxi.state|20"
 "sa2-play|$L/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$B/states/upstream-sa2.state|20"
 "sr2-race|$L/Sega Rally 2 (USA).chd|$B/states/sr2-race.state|20"
 "soulcalibur|$U/SoulCalibur.chd||40"
 "sonicadventure|$U/Sonic Adventure.chd||40"
 "powerstone|$U/Power Stone.chd||40"
 "powerstone2|$U/Power Stone 2.chd||40"
 "virtuatennis2|$U/Virtua Tennis 2.chd||40"
 "jetgrind|$U/Jet Grind Radio.chd||40"
 "crazytaxi2|$U/Crazy Taxi 2.chd||40"
 "msr|$U/Metropolis Street Racer.chd||40"
 "rayman2|$U/Rayman 2 - The Great Escape.chd||40"
 "ikaruga|$U/Ikaruga.chd||40"
 "toycommander|$U/Toy Commander.chd||40"
 "techromancer|$U/Tech Romancer.chd||40"
 "projectjustice|$U/Project Justice.chd||40"
 "dynamitecop|$U/Dynamite Cop!.chd||40"
 "mvc2|$U/Marvel vs. Capcom 2.chd||40"
 "rez|$U/Rez.chd||40"
 "grandia2|$U/Grandia II.chd||40"
 "doa2m|$N/doa2m.zip||40"
 "vs2_2k|$N/vs2_2k.zip||40"
 "dolphin|$A/dolphin.zip||40"
 "fotns|$A/fotns.zip||40"
 "mslug6|$A/mslug6.zip||40"
)
if [ -n "${ONLY:-}" ]; then sel=(); for s in "${SCENES[@]}"; do case " $ONLY " in *" ${s%%|*} "*) sel+=("$s");; esac; done; SCENES=("${sel[@]}"); fi
DUMP="FLYCASTROPHE_GLDUMPDIR=/userdata/dc-core-bench/dump FLYCASTROPHE_GLDUMPMOD=${MOD:-41}"
for entry in "${SCENES[@]}"; do
  IFS='|' read -r name rom state secs <<<"$entry"
  CORE_OPTIONS=$E/core-options-st-off.cfg OUT=$P SECS=$secs GAMES="" DISCS="$name|$rom|$state" bash $E/perf-run-gpu.sh "main|$MAIN|FLYCASTROPHE_GLHASH=1" </dev/null 2>&1 | grep -v pushed
  adb_ shell "rm -rf /userdata/dc-core-bench/dump; mkdir -p /userdata/dc-core-bench/dump" </dev/null
  CORE_OPTIONS=$E/core-options-st-off.cfg OUT=$P SECS=$secs GAMES="" DISCS="$name|$rom|$state" bash $E/perf-run-gpu.sh "off|$NEW|FLYCASTROPHE_GLHASH=1 $DUMP" </dev/null 2>&1 | grep -v pushed
  rm -rf /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check/dump-off
  adb_ pull /userdata/dc-core-bench/dump /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check/dump-off </dev/null >/dev/null 2>&1
  adb_ shell "rm -rf /userdata/dc-core-bench/dump; mkdir -p /userdata/dc-core-bench/dump" </dev/null
  CORE_OPTIONS=$E/core-options-st-on.cfg OUT=$P SECS=$secs GAMES="" DISCS="$name|$rom|$state" bash $E/perf-run-gpu.sh "on|$NEW|FLYCASTROPHE_GLHASH=1 $DUMP" </dev/null 2>&1 | grep -v pushed
  rm -rf /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check/dump-on
  adb_ pull /userdata/dc-core-bench/dump /Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208/check/dump-on </dev/null >/dev/null 2>&1
  adb_ shell "rm -rf /userdata/dc-core-bench/dump" </dev/null
  echo "$name: $(grep -h -m1 -o "Fast Depth: .*" $P/$name-on-r1.log || echo "Fast Depth NOT REPORTED")"
  echo "$name: main and off: $(python3 -I $B/flycastrophe/hashcmp.py $P/$name-main-r1.log $P/$name-off-r1.log | tail -1)"
  echo "$name: off and on: $(python3 -I $E/framediff.py $P/dump-off $P/dump-on $P/$name-worst.png)"
done 2>&1 | tee -a $P/fast-depth-check.txt
echo CHECK DONE
