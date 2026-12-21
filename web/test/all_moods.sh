#!/usr/bin/env bash
# all_moods.sh - give status.sh made-up readings and check that every mood comes out.
# Usage: ./web/test/all_moods.sh

WEB="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export HISTORY="$TMP/h.csv" BRAIN_DIR="$TMP" GUARD_DIR="$TMP" DATA_DIR="$TMP/data" LOAD_TIRED=4
bad=0

# try NAME cpu mem disk temp load : 6 minutes of the same reading, then compare the mood
try() {
    echo "timestamp,cpu_percent,mem_used_percent,disk_used_percent,network_rx_bytes,network_tx_bytes,temperature_c,load_1m" > "$HISTORY"
    awk -v r="$2,$3,$4,0,0,$5,$6" 'BEGIN { for (s = 0; s < 360; s += 2)
        printf "2026-12-20 10:%02d:%02d,%s\n", s / 60, s % 60, r }' >> "$HISTORY"
    "$WEB/status.sh" once > /dev/null
    got=$(grep -o '"mood":"[a-z]*"' "$DATA_DIR/status.json" | cut -d'"' -f4)
    if [ "$got" = "$1" ]; then echo "ok    $1"; else echo "WRONG expected $1, got $got"; bad=1; fi
}

#   mood      cpu mem disk temp load
try happy     20  40  50   45   0.5
try sleeping  1   40  50   45   0.1
try tired     95  40  50   45   1        # high CPU
try tired     20  40  50   45   6        # high load
try hungry    20  40  95   45   0.5
try feverish  20  40  50   91   0.5      # hot
try feverish  20  92  50   NA   0.5      # no sensor: memory is used instead
echo '{"mood":"worried","reason":"disk will reach 93"}' > "$TMP/prediction.json"
try worried   20  40  50   45   0.5
echo '{"mood":"scared","events":[{"check":"ports","message":"new listening port tcp:9999"}]}' > "$TMP/guard.json"
try scared    95  40  95   91   6        # the guard dog wins over everything
exit $bad
