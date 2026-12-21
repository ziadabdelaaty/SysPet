#!/usr/bin/env bash
# guard.sh - the guard dog service: run the checks every INTERVAL seconds.
# This is what the Docker container runs.

DIR="$(cd "$(dirname "$0")" && pwd)"
export OUT_DIR="${OUT_DIR:-/out}"
INTERVAL="${INTERVAL:-60}"

echo "guard: checking every ${INTERVAL}s, writing $OUT_DIR/guard.json"

while true; do
    "$DIR/check.sh"
    sleep "$INTERVAL"
done
