#!/usr/bin/env bash
E=/Volumes/Storage/UMRK/tmp/dc-core-bench/evidence/fcr-nodosumi-20261208
bash $E/fast-depth-check.sh > $E/check.log 2>&1
bash $E/speed.sh > $E/speed.log 2>&1
echo FINAL DONE >> $E/speed.log
