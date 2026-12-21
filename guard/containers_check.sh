#!/usr/bin/env bash
# containers_check.sh - run on the HOST, in the folder with docker-compose.yml:
# is every SysPet container non-root and read-only?
#
# It runs on the host and not inside the guard container on purpose: giving a
# container the Docker socket (/var/run/docker.sock) would give it root on the host.

ids="$(docker compose ps -q)"
[ -n "$ids" ] || { echo "no running containers: start them with docker compose up" >&2; exit 1; }

for id in $ids; do
    docker inspect --format '{{.Name}}|{{.Config.User}}|{{.HostConfig.ReadonlyRootfs}}' "$id"
done | awk -F'|' '
    {
        user = ($2 == "" || $2 == "root" || $2 ~ /^0(:|$)/) ? "ROOT" : "ok (" $2 ")"
        fs   = ($3 == "true") ? "read-only" : "WRITABLE"
        printf "%-28s user: %-14s filesystem: %s\n", $1, user, fs
        if (user == "ROOT" || fs == "WRITABLE") bad++
    }
    END { if (bad) { print bad " container(s) need fixing"; exit 1 } else print "all containers are non-root and read-only" }'
