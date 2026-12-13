#!/bin/bash
# Prints one line:
#   cpu_total cpu_idle mem_used_kib mem_total_kib gpu_state gpu_util vram_used_mib vram_total_mib
# gpu_state is "on", "off" (an NVIDIA chip that is asleep, and is left asleep)
# or "none" (no NVIDIA chip).
read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
total=$((user + nice + system + idle + iowait + irq + softirq + steal))
idle_all=$((idle + iowait))

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

gpu_state=none; gpu_util=0; vram_used=0; vram_total=0
for dev in /sys/bus/pci/devices/*; do
  [[ $(<"$dev/vendor") == 0x10de && $(<"$dev/class") == 0x03* ]] || continue
  gpu_state=off
  # Ask nvidia-smi only when the chip is already awake: asking wakes it, and an
  # awake chip drains the battery.
  if [[ $(<"$dev/power/runtime_status") == active ]] && command -v nvidia-smi >/dev/null; then
    if out=$(timeout 2 nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -1) && [[ $out =~ ^[0-9]+,\ *[0-9]+,\ *[0-9]+$ ]]; then
      IFS=', ' read -r gpu_util vram_used vram_total <<<"$out"
      gpu_state=on
    fi
  fi
  break
done

echo "$total $idle_all $((mem_total - mem_avail)) $mem_total $gpu_state $gpu_util $vram_used $vram_total"
