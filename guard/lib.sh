# lib.sh - the four guard-dog checks (read by check.sh and baseline.sh with "source")
#
# Every check prints ONE LINE PER EVENT in the form   check|message
# and prints nothing when everything is fine.
# Notes for the person (not events) go to stderr (>&2).

# ---- 1. failed logins -----------------------------------------------------
# Counts failed logins that appeared SINCE THE LAST CHECK.
# auth.log: remember how many lines we already read (auth.offset).
# journalctl: remember the time of the last check (journal.since).
check_logins() {
    local pattern='Failed password|authentication failure|Invalid user'
    local new seen total since
    if [ -r "$AUTH_LOG" ]; then
        total=$(wc -l < "$AUTH_LOG")
        if [ ! -f "$STATE_DIR/auth.offset" ]; then     # first run: old lines are history
            echo "$total" > "$STATE_DIR/auth.offset"
            return
        fi
        seen=$(cat "$STATE_DIR/auth.offset")
        [ "$total" -lt "$seen" ] && seen=0             # log was rotated (new file): read it all
        new=$(tail -n +"$((seen + 1))" "$AUTH_LOG" | grep -cE "$pattern")
        echo "$total" > "$STATE_DIR/auth.offset"
    elif command -v journalctl > /dev/null; then
        if [ ! -f "$STATE_DIR/journal.since" ]; then
            date +%s > "$STATE_DIR/journal.since"
            return
        fi
        since=$(cat "$STATE_DIR/journal.since")
        date +%s > "$STATE_DIR/journal.since"
        new=$(journalctl -q --no-pager --since "@$since" 2> /dev/null | grep -cE "$pattern")
    else
        echo "guard: no auth log and no journalctl, login check skipped" >&2
        return
    fi
    if [ "$new" -ge "$LOGIN_LIMIT" ]; then
        echo "logins|$new failed login attempts since the last check"
    fi
}

# ---- 2. new listening ports -----------------------------------------------
# "tcp:22", "udp:53" ... for every port something listens on.
current_ports() {
    ss -H -tuln | awk '{ n = split($5, a, ":"); print $1 ":" a[n] }' | sort -u
}

# Compares the ports now with the saved baseline; a port that is new = event.
check_ports() {
    local base="$STATE_DIR/ports.baseline"
    if [ ! -f "$base" ]; then
        current_ports > "$base"
        echo "guard: saved port baseline ($(wc -l < "$base") ports)" >&2
        return
    fi
    current_ports | comm -13 "$base" - | while read -r port; do
        echo "ports|new listening port $port"
    done
}

# ---- 3. unknown processes with high CPU -----------------------------------
# ps prints "%cpu pid name". %cpu is the CPU time divided by how long the
# process has lived, so a process that has worked hard since it started shows high.
check_cpu() {
    ps -eo %cpu=,pid=,comm= | awk -v lim="$CPU_LIMIT" '
        NR == FNR { if ($1 !~ /^#/) known[$1] = 1; next }   # 1st input: allowed names
        {
            name = $0; sub(/^ *[^ ]+ +[^ ]+ +/, "", name)      # name = everything after pid
            if ($1 + 0 >= lim && !(name in known))
                printf "cpu|unknown process %s (pid %s) uses %s%% CPU\n", name, $2, $1
        }' "$KNOWN_PROCS" -
}

# ---- 4. changed files (sha256sum) -----------------------------------------
# The files from watch.list that exist and can be read, with the HOST_ROOT prefix.
watched_files() {
    grep -v '^#' "$WATCH_LIST" | grep . | while read -r f; do
        [ -r "$HOST_ROOT$f" ] && echo "$HOST_ROOT$f"
    done
}

check_files() {
    local base="$STATE_DIR/files.sha256"
    if [ ! -f "$base" ]; then
        watched_files | while read -r f; do sha256sum "$f"; done > "$base"
        echo "guard: saved hashes of $(wc -l < "$base") files" >&2
        return
    fi
    # sha256sum -c prints "path: OK" or "path: FAILED ..." for every file in the baseline
    sha256sum -c "$base" 2> /dev/null | grep -v ': OK$' | while IFS= read -r line; do
        echo "files|changed or deleted: ${line%%: *}"
    done
}
