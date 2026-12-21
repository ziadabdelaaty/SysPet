#!/usr/bin/env bash
# run_demo.sh - make every guard-dog check fire once, then clean up.
# Safe: uses a fake auth log and a temporary watched file; opens port 8765 on
# localhost only, and runs "yes" for a few seconds.
#
# Usage: ./test/run_demo.sh

GUARD="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
export STATE_DIR="$TMP/state" OUT_DIR="$TMP/out"
export AUTH_LOG="$TMP/auth.log" WATCH_LIST="$TMP/watch.list"

export KNOWN_PROCS="$TMP/known.txt"     # our own list here, so "yes" counts as unknown

touch "$AUTH_LOG"
echo "# nothing is allowed" > "$KNOWN_PROCS"   # not empty: awk needs at least one line
echo "hello" > "$TMP/important.conf"
echo "$TMP/important.conf" > "$WATCH_LIST"

echo "== 1. first run: saves the baselines =="
"$GUARD/check.sh"

echo; echo "== 2. second run: nothing changed =="
"$GUARD/check.sh"

echo; echo "== 3. now we make trouble =="
for i in 1 2 3; do
    echo "Dec 20 18:00:0$i pc sshd[99]: Failed password for root from 10.0.0.5 port 4242 ssh2" >> "$AUTH_LOG"
done
python3 -m http.server 8765 --bind 127.0.0.1 > /dev/null 2>&1 &  PORT_PID=$!
yes > /dev/null &  YES_PID=$!
echo "changed by an attacker" >> "$TMP/important.conf"
sleep 3
"$GUARD/check.sh"
echo; echo "guard.json:"; cat "$OUT_DIR/guard.json"

echo; echo "== 4. clean up and check again =="
kill "$PORT_PID" "$YES_PID"
wait 2> /dev/null
sleep 1
"$GUARD/check.sh"
echo "(the file is still different from its baseline: run baseline.sh to accept it)"

rm -rf "$TMP"
