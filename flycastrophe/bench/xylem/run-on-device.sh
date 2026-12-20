#!/bin/bash
# On the unit: one run of a core in Leaf's RetroArch, start to QUIT. Everything timed here, nothing over SSH.
#   run-on-device.sh CORE ROM STATE|- SECS OPTIONS CAPPED(0|1) [VAR=VALUE ...]
# Writes last.log (RetroArch's log, the core's perf lines included), prints key=value lines.
D=/mnt/sdcard/.fcr-bench; P=/mnt/sdcard/.system/leaf/platforms/mlp1; PORT=55358
core=$1 rom=$2 state=$3 secs=$4 opts=$5 capped=$6; shift 6
ctl() { $P/launcher/bin/jawaka-retroarchctl --timeout-ms 3000 --port $PORT "$@" 2>/dev/null; }
if [ -n "$(pidof retroarch flycast drastic dsperate mupen64plus PPSSPPSDL yabasanshiro)" ]; then echo result=busy; exit 3; fi
# cool down at the lowest clocks, run at the highest. The kernel throttles from 70 C (thermal_zone*/trip_point_0).
C=/sys/devices/system/cpu/cpufreq/policy0; GG=/sys/class/devfreq/fde60000.gpu/governor
# only for timed runs: the unit hung once (2026-12-19) around such a switch, cause unknown
[ -n "$FCR_CPU" ] && { echo powersave > $C/scaling_governor ; echo powersave > $GG; }
for i in $(seq 1 150); do t=$(cat /sys/class/thermal/thermal_zone0/temp); [ "$t" -le "${COOL_MC:-50000}" ] && break; sleep 1; done
# FCR_CPU (kHz) and FCR_GPU (Hz) pin lower clocks, for runs that would reach 70 C at full ones
CK=${FCR_CPU:-1800000}; echo $CK > $C/scaling_max_freq; echo ${FCR_GPU:-800000000} > /sys/class/devfreq/fde60000.gpu/max_freq
echo performance > $C/scaling_governor; echo performance > $GG
below() { awk -v k=$CK '$1 < k {s += $2} END {print s + 0}' $C/stats/time_in_state; }   # 10 ms units below full clock
mkdir -p $D/states $D/saves $D/screenshots $D/home
rm -rf $D/states/* $D/saves/*.blocks $D/screenshots/*
base=$(basename "$rom"); base=${base%.*}; auto=false
if [ "$state" != - ]; then cp "$D/st/$state" "$D/states/$base.state.auto"; auto=true; fi
vs=false; [ "$capped" = 1 ] && vs=true
cp "$D/$opts" $D/retroarch-core-options.cfg
cat > $D/retroarch.cfg <<CFG
config_save_on_exit = "false"
video_driver = "gl"
video_context_driver = "sdl_gl"
video_threaded = "false"
video_hard_sync = "false"
video_fullscreen = "true"
video_vsync = "$vs"
video_shader_enable = "false"
video_gpu_screenshot = "true"
audio_driver = "pulse"
audio_out_rate = "48000"
audio_latency = "128"
audio_sync = "$vs"
audio_volume = "${VOL:--80.000000}"
input_driver = "sdl2"
input_joypad_driver = "sdl2"
input_player2_joypad_index = "7"
network_cmd_enable = "true"
network_cmd_port = "$PORT"
network_remote_enable = "true"
network_remote_enable_user_p1 = "true"
network_remote_base_port = "55400"
libretro_directory = "$D/cores"
libretro_info_path = "$P/info"
core_options_path = "$D/retroarch-core-options.cfg"
global_core_options = "true"
system_directory = "$D/system"
savefile_directory = "$D/saves"
savestate_directory = "$D/states"
screenshot_directory = "$D/screenshots"
sort_savefiles_enable = "false"
sort_savestates_enable = "false"
sort_savefiles_by_content_enable = "false"
sort_savestates_by_content_enable = "false"
sort_screenshots_by_content_enable = "false"
savestate_auto_load = "$auto"
savestate_auto_save = "false"
history_list_enable = "false"
menu_driver = "rgui"
pause_nonactive = "false"
quit_press_twice = "false"
log_verbosity = "true"
CFG
export XDG_RUNTIME_DIR=/run/xylem/xdg WAYLAND_DISPLAY=wayland-1 SDL_VIDEODRIVER=wayland HOME=$D/home FLYCASTROPHE_PERF=1
for kv in "$@"; do export "$kv"; done
cd $D
# REC=FILE: the run's sound goes to a null sink (nothing from the speaker) and is recorded from it, 48 kHz s16 stereo
if [ -n "$REC" ]; then
  export PULSE_SERVER=unix:/run/pulse/native; mod=$(pactl load-module module-null-sink sink_name=fcrbench rate=48000) || { echo result=no_null_sink; exit 1; }
  export PULSE_SINK=fcrbench; parec -d fcrbench.monitor --format=s16le --rate=48000 --channels=2 > "$REC" 2>/dev/null & rec=$!
fi
setsid $P/bin/retroarch --config $D/retroarch.cfg -L "$D/cores/$core" "$rom" --verbose > $D/last.log 2>&1 < /dev/null &
pid=$!
echo "temp_start=$t"
for i in $(seq 1 300); do grep -q "Flycastrophe perf" $D/last.log && break; kill -0 $pid 2>/dev/null || { echo result=died_at_start; exit 1; }; sleep 0.1; done
[ -n "$DRIVE" ] && { setsid $D/drive-loop.sh $D/rapad 55400 "$D/$DRIVE" </dev/null >/dev/null 2>&1 & drive=$!; }
sleep 3
g() { cat /sys/devices/platform/fde60000.gpu/gg_utilisation; }
f0=$(below); set -- $(g); b0=$2 i0=$4; thr=0
for i in $(seq 1 "$secs"); do sleep 1; for c in /sys/class/thermal/cooling_device*/cur_state; do [ "$(cat $c)" = 0 ] || thr=1; done; done
set -- $(g); b1=$2 i1=$4; f1=$(below)
echo "throttled=$thr below_clock_ms=$(( (f1 - f0) * 10 ))"
awk -v b=$((b1-b0)) -v i=$((i1-i0)) 'BEGIN{printf "gpu_busy_pct=%.2f\n", b*100/(b+i)}'
echo "temp_end=$(cat /sys/class/thermal/thermal_zone0/temp) cpu_khz=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq) gpu_hz=$(cat /sys/class/devfreq/fde60000.gpu/cur_freq)"
if [ -n "$SHOT" ]; then ctl raw-send SCREENSHOT >/dev/null; p=0; for i in $(seq 1 40); do sleep 0.25; s=$(stat -c %s $D/screenshots/*.png 2>/dev/null | head -1); [ "${s:-0}" -gt 0 ] && [ "$s" = "$p" ] && break; p=${s:-0}; done; fi
[ -n "$drive" ] && { kill -TERM -- -$drive 2>/dev/null; $D/rapad 55400 --hold 20 --gap 0 A+B+X+Y+START+UP+DOWN+LEFT+RIGHT+LT+RT+SL+SU 2>/dev/null; }
kill -0 $pid 2>/dev/null || { echo result=died; exit 1; }
ctl raw-send QUIT >/dev/null; ctl raw-send QUIT >/dev/null
for i in $(seq 1 200); do kill -0 $pid 2>/dev/null || break; sleep 0.1; done
[ -n "$rec" ] && { kill $rec; pactl unload-module $mod; }
if kill -0 $pid 2>/dev/null; then echo result=hung_at_exit; kill -9 $pid; else wait $pid; echo "exit=$?"; echo result=ok; fi
