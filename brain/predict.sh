#!/usr/bin/env bash
# predict.sh - run the brain once and print the prediction with a reason.
#
# Usage:  ./predict.sh [history.csv]
# Settings (environment variables):
#   HORIZON_MIN  how far ahead to predict, minutes   (default 30)
#   WINDOW_MIN   how much recent history to use       (default 10)
#   OUT_DIR      if set, write prediction.json and brain.log there
#   CONF         thresholds file                      (default: next to this script)

DIR="$(cd "$(dirname "$0")" && pwd)"
HISTORY="${1:-${HISTORY:-/history/history.csv}}"
CONF="${CONF:-$DIR/thresholds.conf}"

[ -r "$HISTORY" ] || { echo "brain: cannot read $HISTORY" >&2; exit 1; }
[ -r "$CONF" ]    || { echo "brain: cannot read $CONF" >&2; exit 1; }

awk -F',' \
    -v H="$(( ${HORIZON_MIN:-30} * 60 ))" \
    -v W="$(( ${WINDOW_MIN:-10} * 60 ))" \
    -v OUT="$OUT_DIR" \
    -f "$DIR/lib.awk" -f "$DIR/predict.awk" "$CONF" "$HISTORY" || exit 1

# swap in the new file in one step, so the web page never reads half a file
if [ -n "$OUT_DIR" ] && [ -f "$OUT_DIR/prediction.json.tmp" ]; then
    mv "$OUT_DIR/prediction.json.tmp" "$OUT_DIR/prediction.json"
fi
