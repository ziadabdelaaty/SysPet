#!/usr/bin/env bash
# backtest.sh - compare moving average vs trend on a recorded history.
# Use the output as evidence for "why it fits our data".
#
# Usage:  ./backtest.sh history.csv
#         HORIZON_MIN=5 ./backtest.sh evidence/stress-diary/cpu-test.csv

DIR="$(cd "$(dirname "$0")" && pwd)"
HISTORY="${1:-${HISTORY:-/history/history.csv}}"
CONF="${CONF:-$DIR/thresholds.conf}"

[ -r "$HISTORY" ] || { echo "brain: cannot read $HISTORY" >&2; exit 1; }

awk -F',' \
    -v H="$(( ${HORIZON_MIN:-30} * 60 ))" \
    -v W="$(( ${WINDOW_MIN:-10} * 60 ))" \
    -f "$DIR/lib.awk" -f "$DIR/backtest.awk" "$CONF" "$HISTORY"
