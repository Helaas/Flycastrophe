#!/bin/bash
# On the unit: a list of runs, one after another, with nothing needed from the network until they're done. Started detached.
#   batch-on-device.sh JOBS     lines: label|core|rom|state or -|seconds|options|capped 0/1|VAR=VALUE ...
# Results in batch/<label>.{meta,log,png}; batch/DONE at the end. The launcher is paused meanwhile and always put back.
D=/mnt/sdcard/.fcr-bench; O=$D/batch; rm -rf $O; mkdir -p $O; C=/sys/devices/system/cpu/cpufreq/policy0; G=/sys/class/devfreq/fde60000.gpu
back() { echo 1800000 > $C/scaling_max_freq; echo 800000000 > $G/max_freq; echo schedutil > $C/scaling_governor; echo simple_ondemand > $G/governor; for n in jawakad jawaka-launcher; do for p in $(pidof $n); do kill -CONT $p; done; done; }
[ -z "$(pidof retroarch flycast drastic dsperate mupen64plus PPSSPPSDL yabasanshiro)" ] || { echo busy > $O/DONE; exit 3; }
trap 'back; echo "ended $(date +%T)" > $O/DONE' EXIT; trap 'exit 1' TERM INT
for n in jawakad jawaka-launcher; do for p in $(pidof $n); do kill -STOP $p; done; done
while IFS='|' read -r label core rom state secs opts capped env; do [ -n "$label" ] || continue
  echo "$(date +%T) $label" >> $O/progress
  env $env $D/run-on-device.sh "$core" "$D/roms/$rom" "$state" "$secs" "opts/$opts" "$capped" < /dev/null > $O/$label.meta 2>&1
  cp $D/last.log $O/$label.log; cp $D/screenshots/*.png $O/$label.png 2>/dev/null
done < "$1"
