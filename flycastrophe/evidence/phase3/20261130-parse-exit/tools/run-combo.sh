B=/Volumes/Storage/UMRK/tmp/dc-core-bench; E=$B/evidence/fcr-combo-20261130; export BENCH_HOST=$B; cd $B; . $B/lib-bench.sh; D="$LEAF_SD/Roms/DC"; R=flycastrophe/perf-run-cfg.sh
Q=flycastrophe/quit-loop.sh
for d in 15000 100000; do bash $Q $E/delay-$d 12 "port|fcr-portdl|FCR_TEST_TERM_DELAY=$d" "combo|fcr-combodl|FCR_TEST_TERM_DELAY=$d" 2>&1 | grep -v pushed > $E/delay-$d.txt; done
TOGGLE=1 bash $Q $E/toggle 6 "combo|fcr-combo|X=1" 2>&1 | grep -v pushed > $E/toggle.txt
bash $Q $E/natural 40 "port|fcr-d128|X=1" "combo|fcr-combo|X=1" 2>&1 | grep -v pushed > $E/natural.txt
bash flycastrophe/rewind-run.sh $E/rewind "base|fcr-b030" "combo|fcr-combo" 2>&1 | grep -v pushed > $E/rewind.txt
SR="sr2|$D/Sega Rally 2 (USA).chd|$B/states/sr2-race.state"; AR="armada|$D/Armada (USA).chd|$B/states/armada-base.state"; SA="sa2|$D/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$B/states/upstream-sa2.state"
GAMES= DISCS="$SR;$AR;$SA" OUT=$E/runahead CAPPED=1 SECS=14 EXTRA_CFG='run_ahead_enabled = "true"\nrun_ahead_frames = "1"\nrun_ahead_secondary_instance = "false"\n' bash $R "base|fcr-b030|" "combo|fcr-combo|" > $E/runahead.log 2>&1
GAMES="crazy-taxi sa2" DISCS="nfl2k2|$D/NFL 2K2 (USA).chd|/Volumes/Storage/UMRK/tmp/flycastrophe-pgo/kcw/states/nfl2k2-play.state;$AR;$SR" OUT=$E/speed SECS=25 ROUNDS=3 bash $R "base|fcr-b030|" "port|fcr-d128|" "combo|fcr-combo|" > $E/speed.log 2>&1
GAMES= DISCS="ce|$D/Sonic Adventure 2 (Europe) (En,Ja,Fr,De,Es).chd|$B/states/sa2-hero-intro.state" OUT=$E/city CAPPED=1 SECS=100 ROUNDS=2 bash $R "base|fcr-b030|" "combo|fcr-combo|" > $E/city.log 2>&1
GAMES= DISCS="sr2attract|$D/Sega Rally 2 (USA).chd|" OUT=$E/attract CAPPED=1 SECS=170 bash $R "base|fcr-b030|" "combo|fcr-combo|" > $E/attract.log 2>&1
F=/Volumes/Storage/UMRK/.worktrees/flycastrophe-dc128/flycastrophe/bench/device-checks/frame-check.sh
CARD=1 bash $F $E/frame-check fcr-b030 fcr-combo > $E/frame-check.log 2>&1
CARD=1 SECS=150 ONLY="capsnk ggxx vf4" bash $F $E/frame-check-long fcr-b030 fcr-combo > $E/frame-check-long.log 2>&1
