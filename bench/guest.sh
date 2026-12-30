#!/bin/sh
# Linux VM only. Include node, PTYs, esbuild and Compose via cgroup membership.
set -eu
id=$1
case "$id" in *[!0-9a-f]*|'') exit 2;; esac
while :; do
  cg=/sys/fs/cgroup/system.slice/docker-$id.scope
  if [ ! -d "$cg" ]; then cg=/sys/fs/cgroup/docker/$id; fi
  peak=0; current=0; rss=0; total=0
  if [ -r "$cg/cgroup.procs" ]; then
    peak=$(cat "$cg/memory.peak" || echo 0)
    current=$(cat "$cg/memory.current" || echo 0)
    for pid in $(cat "$cg/cgroup.procs"); do
      if read -r size pages rest <"/proc/$pid/statm"; then total=$((total+pages)); fi
    done
    rss=$((total*4))
  fi
  read -r stamp rest </proc/uptime
  used=$(awk '/MemTotal:/{t=$2}/MemAvailable:/{a=$2}END{print t-a}' /proc/meminfo)
  echo "$stamp $rss $current $peak $used"
  sleep .035
done
