#!/usr/bin/env bash
# Stop this bench, all of it, and leave the unit as it was: returns once nothing of ours runs on either side.
. "$(dirname "$0")/lib.sh"
P='xylem/(speed|picture3|audio|playcheck|train)\.sh'
pkill -KILL -f "$P"; for i in $(seq 1 20); do pgrep -f "$P" >/dev/null || break; sleep 0.5; done
sh_ 'for p in $(ps -o pid,args | grep "[r]un-on-device.sh" | awk "{print \$1}"); do kill $p; done
for p in $(ps -o pid,args | grep "[f]cr-bench/retroarch.cfg" | awk "{print \$1}"); do kill $p; done
for i in $(seq 1 50); do ps -o args | grep -q "[f]cr-bench/retroarch.cfg" || break; sleep 0.2; done'
restore_unit; rmdir /tmp/fcr10.lock 2>/dev/null; echo "stopped; games running: $(games_running)"
