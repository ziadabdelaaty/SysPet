#!/usr/bin/env bash
# baseline.sh - accept the machine as it is NOW as "normal":
# save the listening ports and the file hashes again.
# Run it after a change you made on purpose (new program, edited /etc/hosts ...).

DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/guard.conf"
. "$DIR/lib.sh"
mkdir -p "$STATE_DIR" || exit 1

rm -f "$STATE_DIR/ports.baseline" "$STATE_DIR/files.sha256"
check_ports      # with no baseline, these two just save a new one
check_files
