#!/usr/bin/env bash
# run.sh - run the whole pet WITHOUT Docker (Ubuntu or WSL).
#
# Usage:  ./run.sh        then open http://localhost:8080      Ctrl+C stops everything
#         PORT=9000 ./run.sh                 another port
#         CPU_TIRED=40 ./run.sh              change a limit (see web/moods.conf)

cd "$(dirname "$0")" || exit 1
PORT="${PORT:-8080}"
RUN="$PWD/run"                          # everything the services write goes here (not in Git)
mkdir -p "$RUN/brain" "$RUN/guard" "$RUN/guard-state" web/data
rm -f "$RUN/brain/prediction.json" "$RUN/guard/guard.json" web/data/status.json   # from the last run
rm -f "$RUN/guard-state/ports.baseline"      # ports open right now = normal

PIDS=()
trap 'kill "${PIDS[@]}" 2> /dev/null' EXIT
trap exit INT TERM

# web page (first, so the guard dog sees its port as normal)
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory web > "$RUN/web.log" 2>&1 &
PIDS+=($!)
sleep 1
kill -0 "${PIDS[0]}" 2> /dev/null || { echo "The web server did not start:"; tail -n 1 "$RUN/web.log"; exit 1; }

# senses
LOG_FILE="$RUN/history.csv" bash collector/collect.sh > /dev/null &                              PIDS+=($!)
# brain
HISTORY="$RUN/history.csv" OUT_DIR="$RUN/brain" INTERVAL=10 bash brain/brain.sh > "$RUN/brain.log" 2>&1 &    PIDS+=($!)
# guard dog
STATE_DIR="$RUN/guard-state" OUT_DIR="$RUN/guard" INTERVAL=30 bash guard/guard.sh > "$RUN/guard.log" 2>&1 &  PIDS+=($!)

echo "SysPet is running:  http://localhost:$PORT     (Ctrl+C to stop)"
echo "Mood changes:"
# joins them all for the page, and prints every mood change here
HISTORY="$RUN/history.csv" BRAIN_DIR="$RUN/brain" GUARD_DIR="$RUN/guard" bash web/status.sh &    PIDS+=($!)
wait
