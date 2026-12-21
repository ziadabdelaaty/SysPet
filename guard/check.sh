#!/usr/bin/env bash
# check.sh - run the four guard-dog checks once and decide if the pet is scared.
#
# Usage:  ./check.sh
# Settings: see guard.conf (all can be changed with environment variables)
# The first run only saves the baselines (what "normal" looks like).

DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/guard.conf"
. "$DIR/lib.sh"
mkdir -p "$STATE_DIR" || exit 1

now=$(date +%s)
events="$(check_logins; check_ports; check_cpu; check_files)"   # "check|message" lines

if [ -n "$events" ]; then mood="scared"; else mood="ok"; fi

# print every event, then the mood
if [ -n "$events" ]; then
    echo "$events" | while IFS='|' read -r check message; do
        printf '%-8s %s\n' "[$check]" "$message"
    done
else
    echo "all 4 checks ok: logins, ports, cpu, files"
fi
echo "MOOD: $mood"

# files for the web page
if [ -n "$OUT_DIR" ]; then
    mkdir -p "$OUT_DIR"
    [ -n "$events" ] && echo "$events" | sed "s/^/$now|/" >> "$OUT_DIR/guard.log"
    echo "$events" | awk -F'|' -v t="$now" -v mood="$mood" '
        NF >= 2 {
            gsub(/["\\]/, "", $2)                       # keep the JSON valid
            list = list (list == "" ? "" : ",") \
                   sprintf("{\"check\":\"%s\",\"message\":\"%s\"}", $1, $2)
        }
        END { printf "{\"time\":%d,\"mood\":\"%s\",\"events\":[%s]}\n", t, mood, list }
    ' > "$OUT_DIR/guard.json.tmp"
    mv "$OUT_DIR/guard.json.tmp" "$OUT_DIR/guard.json"   # one step: never half a file
fi
