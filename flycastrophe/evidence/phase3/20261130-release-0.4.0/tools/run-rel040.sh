B=/Volumes/Storage/UMRK/tmp/dc-core-bench; E=$B/evidence/fcr-rel040-20261130; mkdir -p $E; export BENCH_HOST=$B; cd $B; . $B/lib-bench.sh; D="$LEAF_SD/Roms/DC"
(shasum -a 256 out/fcr-r030_libretro.so out/fcr-r040_libretro.so out/fcr-r040off_libretro.so) > $E/cores.sha256
sh_ "cd $DEV_DIR/cores && rm -f fcr-b030* fcr-ex* fcr-d128* fcr-portdl* fcr-combo*" >/dev/null
SR="sr2|$D/Sega Rally 2 (USA).chd|$B/states/sr2-race.state"; AR="armada|$D/Armada (USA).chd|$B/states/armada-base.state"; N="nfl2k2|$D/NFL 2K2 (USA).chd|/Volumes/Storage/UMRK/tmp/flycastrophe-pgo/kcw/states/nfl2k2-play.state"
GAMES="crazy-taxi sa2" DISCS="$N;$AR;$SR" OUT=$E/speed SECS=25 ROUNDS=2 bash flycastrophe/perf-run-cfg.sh "r030|fcr-r030|" "off|fcr-r040off|" "r040|fcr-r040|" > $E/speed.log 2>&1
bash flycastrophe/quit-loop.sh $E/quits 20 "r040|fcr-r040|X=1" 2>&1 | grep -v pushed > $E/quits.txt
TOGGLE=1 bash flycastrophe/quit-loop.sh $E/toggle 4 "r040|fcr-r040|X=1" 2>&1 | grep -v pushed > $E/toggle.txt
prepare_device fcr-r040 >/dev/null </dev/null; trap 'stop_ra; resume_launcher' EXIT; pause_launcher; mkdir -p $E/boot
for g in "Power Stone (USA)" "Daytona USA 2001 (Europe) (En,Fr,De,Es)" "Sega Rally 2 (USA)" "Headhunter (Europe) (EnFrDeEs) (Disc 1)" "Dead or Alive 2 (USA)" "NFL 2K2 (USA)"; do
 sh_ "rm -f '$DEV_DIR/states/'*; true" >/dev/null </dev/null; write_ra_cfg 0; start_ra fcr-r040 "$D/$g.chd" </dev/null || { echo "$g start failed"; continue; }
 sleep 40; screenshot "$E/boot/${g%% (*}.png" >/dev/null 2>&1; a="$(sh_ 'pidof retroarch; true')"; ra_cmd "raw-send QUIT" >/dev/null </dev/null; ra_cmd "raw-send QUIT" >/dev/null </dev/null
 q="$(sh_ 'for i in $(seq 1 100); do pidof retroarch >/dev/null || { echo gone; break; }; sleep 0.1; done')"; adb_ exec-out cat "$DEV_DIR/retroarch.log" > "$E/boot/${g%% (*}.log" </dev/null
 echo "$g alive=${a:-NO} exit=${q:-HANG} errors=$(grep -cE 'SIGSEGV|Fatal|Verify|terminate' "$E/boot/${g%% (*}.log")"; done > $E/boot.txt 2>&1
