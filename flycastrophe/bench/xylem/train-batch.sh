#!/usr/bin/env bash
# PGO training as one detached batch (batch.sh): train-batch.sh OUTDIR JOBS, then the counters from the unit into OUTDIR/gcda
. "$(dirname "$0")/lib.sh"; OUT=$1; mkdir -p "$OUT"
send "$B/opts-train.cfg" $D/opts/train.cfg && sh_ "rm -rf $D/gcda; mkdir -p $D/gcda" || exit 1
"$B/batch.sh" "$OUT" "$2" || exit 1
rm -rf "$OUT/gcda"; ssh "${SSHO[@]}" root@$UNIT "tar -C $D -cf - gcda" < /dev/null | tar -xf - -C "$OUT"
echo "pulled $(ls "$OUT/gcda" | wc -l | tr -d ' ') files, $(ls "$OUT/gcda" | grep -c '#rend#') of the renderer"; echo TRAIN DONE
