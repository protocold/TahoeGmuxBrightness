#!/bin/sh
# Load GmuxBrightness.kext and restore the saved brightness level.
# Retries both operations: kernelmanagerd is often not ready when
# LaunchDaemons fire early in boot.
LEVEL=$(cat /usr/local/hd3000/brightness-level 2>/dev/null || echo 25000)
for i in $(seq 1 30); do
  /sbin/kmutil load -p /usr/local/hd3000/GmuxBrightness.kext 2>/dev/null
  /usr/local/bin/gmuxbl "$LEVEL" 2>/dev/null && exit 0
  sleep 2
done
exit 1
