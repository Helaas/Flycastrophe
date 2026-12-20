# The Mac side of the Xylem bench: one unit over SSH.
UNIT=${FCR_UNIT:?address of the MLP1}; D=/mnt/sdcard/.fcr-bench
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSHO=(-i "${FCR_SSH_KEY:?}" -o IdentitiesOnly=yes -o BatchMode=yes -o LogLevel=ERROR -o StrictHostKeyChecking=yes
  -o "UserKnownHostsFile=${FCR_KNOWN_HOSTS:-$HOME/.ssh/known_hosts}" -o ControlMaster=auto -o ControlPersist=60 -o "ControlPath=/tmp/fcr10-%C")
sh_() { ssh "${SSHO[@]}" root@$UNIT "$@" </dev/null; }
send() { ssh "${SSHO[@]}" root@$UNIT "cat > '$2'" <"$1"; }   # host file, path on the unit
fetch() { sh_ "cat '$1'" >"$2"; }
send_core() { # arm
  local f="${FCR_CORES:?folder of fcr-<arm>_libretro.so files}/$1_libretro.so" a b; a=$(shasum -a 256 "$f" | cut -c1-64); b=$(sh_ "sha256sum $D/cores/$1_libretro.so 2>/dev/null" | cut -c1-64)
  [ "$a" = "$b" ] || { sh_ "mkdir -p $D/cores"; send "$f" "$D/cores/$1_libretro.so"; [ "$a" = "$(sh_ "sha256sum $D/cores/$1_libretro.so" | cut -c1-64)" ]; }
}
# "none", the PIDs, or "unreachable": an empty answer is never taken for "nothing runs"
games_running() { sh_ 'p=$(pidof retroarch flycast drastic dsperate mupen64plus PPSSPPSDL yabasanshiro); echo "${p:-none}"' || echo unreachable; }
setup_unit() { # the launcher paused, governors up; undone by restore_unit
  sh_ 'for n in jawakad jawaka-launcher; do for p in $(pidof $n); do kill -STOP $p; done; done
echo performance > /sys/devices/system/cpu/cpufreq/policy0/scaling_governor; echo performance > /sys/class/devfreq/fde60000.gpu/governor'
}
restore_unit() {
  sh_ 'echo 1800000 > /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq; echo 800000000 > /sys/class/devfreq/fde60000.gpu/max_freq; echo schedutil > /sys/devices/system/cpu/cpufreq/policy0/scaling_governor; echo simple_ondemand > /sys/class/devfreq/fde60000.gpu/governor
for n in jawakad jawaka-launcher; do for p in $(pidof $n); do kill -CONT $p; done; done'
}
