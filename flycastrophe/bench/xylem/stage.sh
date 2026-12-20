#!/usr/bin/env bash
# Stage scripts, options, BIOS files and savestates onto the unit.
. "$(dirname "$0")/lib.sh"
H="$B/.."; BIOS="${FCR_BIOS:?folder of BIOS files}"; STATES="${FCR_STATES:?folder of savestates}"
sh_ "mkdir -p $D/st $D/system/dc $D/cores $D/states $D/saves $D/opts"
send "$B/run-on-device.sh" $D/run-on-device.sh; send "$H/rapad" $D/rapad; send "$H/drive-loop.sh" $D/drive-loop.sh
send "$H/drive-generic.txt" $D/drive-generic.txt; send "$B/drive-boot.txt" $D/drive-boot.txt
for f in "$B"/opts/*.cfg; do send "$f" "$D/opts/${f##*/}"; done
send "$BIOS/dc_boot.bin" $D/system/dc/dc_boot.bin; send "$BIOS/dc_flash.bin" $D/system/dc/dc_flash.bin
for z in naomi naomi2 awbios; do [ "$(sh_ "stat -c %s $D/system/dc/$z.zip 2>/dev/null")" = "$(stat -f %z "$BIOS/$z.zip")" ] || send "$BIOS/$z.zip" $D/system/dc/$z.zip; done
for s in upstream-crazy-taxi upstream-sa2 sr2-race sa2-hero-intro; do send "$STATES/$s.state" $D/st/$s.state; done
find "$STATES" -name "*.raw.state" | while read -r s; do n=$(echo "${s#$STATES/}" | cut -d/ -f1)-$(basename "$s" | tr -c 'A-Za-z0-9._\n' _); send "$s" "$D/st/$n"; echo "$n"; done
sh_ "ls $D/st; du -sh $D"
