#!/usr/bin/env bash
# The Mac's side of batch-on-device.sh: sends the job list and the cores, starts it detached, waits, fetches everything once.
#   batch.sh OUTDIR JOBS   (a drop of the network only delays the fetch)
. "$(dirname "$0")/lib.sh"; OUT=$1 JOBS=$2; mkdir -p "$OUT"
g=$(games_running); [ "$g" = none ] || { echo "not starting: $g"; exit 1; }
for c in $(cut -d'|' -f2 "$JOBS" | sort -u); do send_core ${c%_libretro.so} || { echo "upload of $c failed"; exit 1; }; done
send "$B/batch-on-device.sh" $D/batch-on-device.sh; send "$B/run-on-device.sh" $D/run-on-device.sh; send "$JOBS" $D/jobs
sh_ "rm -f $D/batch/DONE; setsid $D/batch-on-device.sh $D/jobs < /dev/null > $D/batch.out 2>&1 &"
until sh_ "test -f $D/batch/DONE" 2>/dev/null; do sleep ${POLL:-10}; done
ssh "${SSHO[@]}" root@$UNIT "tar -C $D -cf - batch" < /dev/null | tar -xf - -C "$OUT" --strip-components 1; cat "$OUT/progress" "$OUT/DONE"; echo BATCH DONE
