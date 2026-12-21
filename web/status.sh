#!/usr/bin/env bash
# status.sh - joins the four parts into ONE file for the web page.
#
# Every INTERVAL seconds:
#   history.csv (senses) + prediction.json (brain) + guard.json (guard dog)
#     -> decide the mood -> data/status.json (the page reads it)
# When the mood changes, one line goes to the screen and to alerts.log.
#
# Usage:  ./status.sh          loop for ever
#         ./status.sh once     write status.json one time
# The limits are in moods.conf.

DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/moods.conf"
HISTORY="${HISTORY:-/history/history.csv}"
BRAIN_DIR="${BRAIN_DIR:-/brain}"
GUARD_DIR="${GUARD_DIR:-/guard}"
DATA_DIR="${DATA_DIR:-$DIR/data}"
INTERVAL="${INTERVAL:-2}"
ALERTS="$DATA_DIR/alerts.log"
mkdir -p "$DATA_DIR"

# at_least A B: true if A >= B (bash cannot compare decimals, awk can)
at_least() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 >= b + 0) }'; }

# json_text FILE KEY: every "KEY":"text" in FILE, joined with "; "
json_text() { grep -o "\"$2\":\"[^\"]*\"" "$1" 2> /dev/null | cut -d'"' -f4 | paste -sd';' - | sed 's/;/; /g'; }

# The mood rules, most urgent first. Sets: mood, type (alert colour), reason.
choose_mood() {
    type=warning
    if [ "$guard_mood" = scared ]; then
        mood=scared; type=danger
        reason="Guard dog: $(json_text "$GUARD_DIR/guard.json" message)"
    elif [ "$temp" != null ] && at_least "$temp" "$TEMP_FEVER"; then
        mood=feverish; reason="The CPU is at $temp C (limit $TEMP_FEVER)"
    elif [ "$temp" = null ] && at_least "$mem" "$MEM_FEVER"; then
        mood=feverish; reason="Memory is $mem% full (limit $MEM_FEVER%)"
    elif at_least "$cpu10" "$CPU_TIRED"; then
        mood=tired; reason="CPU is at $(printf %.0f "$cpu10")% (limit $CPU_TIRED%)"
    elif at_least "$load" "$LOAD_TIRED"; then
        mood=tired; reason="Load average is $load (limit $LOAD_TIRED)"
    elif at_least "$disk" "$DISK_HUNGRY"; then
        mood=hungry; reason="The disk is $disk% full (limit $DISK_HUNGRY%)"
    elif [ "$brain_mood" = worried ]; then
        mood=worried; reason="Brain: $brain_reason"
    elif ! at_least "$idle_cpu" "$SLEEP_CPU"; then
        mood=sleeping; type=normal; reason="Nothing to do for the last $SLEEP_MIN minutes"
    else
        mood=happy; type=normal; reason="Everything is below the warning levels"
    fi
}

# The last 5 lines of alerts.log ("time|type|message") as JSON, newest first
alerts_json() {
    tail -n 5 "$ALERTS" 2> /dev/null | awk -F'|' '
        { list = sprintf("{\"time\":%d,\"type\":\"%s\",\"message\":\"%s\"}", $1, $2, $3) (NR > 1 ? "," : "") list }
        END { print "[" list "]" }'
}

update() {
    # header + the last hour (the collector writes about one line per second)
    local summary
    summary=$( { head -n 1 "$HISTORY"; tail -n 3700 "$HISTORY"; } 2> /dev/null |
               awk -F',' -v SLEEP="$((SLEEP_MIN * 60))" -f "$DIR/history.awk") || return
    read -r time cpu cpu10 mem disk temp load idle_cpu history <<< "$summary"

    guard_mood=$(json_text "$GUARD_DIR/guard.json" mood)
    brain_mood=$(json_text "$BRAIN_DIR/prediction.json" mood)
    brain_reason=$(json_text "$BRAIN_DIR/prediction.json" reason)

    choose_mood
    if [ "$mood" != "$last_mood" ]; then
        echo "$(date +%s)|$type|${mood^}: $reason" | tee -a "$ALERTS"
        last_mood=$mood
    fi

    case "$brain_mood" in
        worried) prediction="Trouble ahead!" ;;
        ok)      prediction="No issues predicted!" ;;
        *)       prediction="Still learning..."; brain_reason="The brain needs a few readings first." ;;
    esac

    # write a temporary file, then swap it in: the page never reads half a file
    cat > "$DATA_DIR/status.json.tmp" << EOF
{"time":$time,"cpu":$cpu,"ram":$mem,"disk":$disk,"temperature":$temp,"load":$load,
"mood":"$mood","reason":"$reason",
"prediction":{"status":"$prediction","reason":"$brain_reason"},
"alerts":$(alerts_json),
"history":$history}
EOF
    mv "$DATA_DIR/status.json.tmp" "$DATA_DIR/status.json"
}

last_mood=""
if [ "$1" = once ]; then update; exit; fi
while true; do
    update
    sleep "$INTERVAL"
done
