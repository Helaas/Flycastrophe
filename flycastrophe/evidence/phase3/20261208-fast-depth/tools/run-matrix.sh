#!/usr/bin/env bash
B=/Volumes/Storage/UMRK/tmp/dc-core-bench; E=$B/evidence/fcr-nodosumi-20261208
export ADB_SERIAL="${ADB_SERIAL:?the adb serial of the Miniloong Pocket 1}" BENCH_HOST=$B
A="FCR_X_FASTDEPTH=1 FCR_X_DISCARD=1 FCR_X_CLEAR=1"
OUT=$E/uncapped SECS=25 ROUNDS=2 SHOT=1 bash $E/perf-run-gpu.sh "base|fcr-nodo|" "depth|fcr-nodo|FCR_X_FASTDEPTH=1" "discard|fcr-nodo|FCR_X_DISCARD=1" "clear|fcr-nodo|FCR_X_CLEAR=1" "all|fcr-nodo|$A"
OUT=$E/capped SECS=25 ROUNDS=2 CAPPED=1 bash $E/perf-run-gpu.sh "base|fcr-nodo|" "depth|fcr-nodo|FCR_X_FASTDEPTH=1" "all|fcr-nodo|$A"
OUT=$E/uncapped-2x SECS=25 ROUNDS=2 CORE_OPTIONS=$E/core-options-2x.cfg bash $E/perf-run-gpu.sh "base|fcr-nodo|" "depth|fcr-nodo|FCR_X_FASTDEPTH=1" "all|fcr-nodo|$A"
OUT=$E/capped-2x SECS=25 ROUNDS=1 CAPPED=1 CORE_OPTIONS=$E/core-options-2x.cfg bash $E/perf-run-gpu.sh "base|fcr-nodo|" "all|fcr-nodo|$A"
echo MATRIX DONE
