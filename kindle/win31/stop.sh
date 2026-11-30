#!/bin/sh
# Stop Windows 3.1 (DOSBox). Usage: sh /mnt/us/win31/stop.sh
D=/mnt/us/win31
PIDS=""
[ -f "$D/dosbox.pid" ] && PIDS=$(cat "$D/dosbox.pid")
# Fallback: any process running our dosbox binary
for c in /proc/[0-9]*/cmdline; do
  if tr '\0' ' ' < "$c" 2>/dev/null | grep -q "$D/bin/dosbox"; then
    p=${c#/proc/}; PIDS="$PIDS ${p%/cmdline}"
  fi
done
STOPPED=0
for PID in $PIDS; do
  kill -0 "$PID" 2>/dev/null || continue
  kill "$PID"
  for i in 1 2 3 4 5; do kill -0 "$PID" 2>/dev/null || break; sleep 1; done
  kill -0 "$PID" 2>/dev/null && kill -9 "$PID"
  STOPPED=1
done
rm -f "$D/dosbox.pid"
[ $STOPPED = 1 ] && echo "stopped" || echo "not running"
