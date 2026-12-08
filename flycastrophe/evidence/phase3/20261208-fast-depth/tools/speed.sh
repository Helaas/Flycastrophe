#!/usr/bin/env bash
# Fast Depth's speed runs: main, and the new core with the option off and on, at three internal resolutions,
# without a frame limit (2 rounds) and with one (1 round). The bench's still scenes, GPU load sampled.
B=/Volumes/Storage/UMRK/tmp/dc-core-bench; E=$B/evidence/fcr-nodosumi-20261208
export ADB_SERIAL="${ADB_SERIAL:?the adb serial of the Miniloong Pocket 1}" BENCH_HOST=$B
for r in 640x480 960x720 1280x960; do
  for round in 1 2; do
    for run in "main|fcr-main6199|off" "off|fcr-fd3|off" "on|fcr-fd3|on"; do
      IFS='|' read -r label arm opt <<<"$run"
      CORE_OPTIONS=$E/core-options-$r-$opt.cfg OUT=$E/speed/uncapped-$r-r$round SECS=25 bash $E/perf-run-gpu.sh "$label|$arm|" </dev/null 2>&1 | grep -v pushed
    done
  done
  for run in "main|fcr-main6199|off" "on|fcr-fd3|on"; do
    IFS='|' read -r label arm opt <<<"$run"
    CORE_OPTIONS=$E/core-options-$r-$opt.cfg OUT=$E/speed/capped-$r CAPPED=1 SECS=25 bash $E/perf-run-gpu.sh "$label|$arm|" </dev/null 2>&1 | grep -v pushed
  done
done
echo SPEED DONE
