#!/usr/bin/env bash
# brain.sh - the brain service: make a new prediction every INTERVAL seconds.
# This is what the Docker container runs.

DIR="$(cd "$(dirname "$0")" && pwd)"
export HISTORY="${HISTORY:-/history/history.csv}"
export OUT_DIR="${OUT_DIR:-/out}"
INTERVAL="${INTERVAL:-30}"

mkdir -p "$OUT_DIR"
echo "brain: reading $HISTORY, writing $OUT_DIR/prediction.json every ${INTERVAL}s"

while true; do
    "$DIR/predict.sh" "$HISTORY"         # an error (e.g. no history yet) does not stop the loop
    sleep "$INTERVAL"
done
