# The guard dog service: small Alpine image with the tools the checks use
FROM alpine:3.20

# bash: the scripts   procps: ps with %cpu   iproute2: ss   coreutils: sha256sum, tail
RUN apk add --no-cache bash procps iproute2 coreutils

# run as a normal user, not root. Group "adm" (gid 4, same as Ubuntu)
# is allowed to read the host's /var/log/auth.log.
RUN adduser -D -u 1001 guard \
 && addgroup guard adm \
 && mkdir -p /out /state \
 && chown guard /out /state

WORKDIR /app
COPY check.sh guard.sh baseline.sh lib.sh guard.conf known_processes.txt watch.list ./
RUN chmod +x *.sh

USER guard
ENV HOST_ROOT=/host \
    AUTH_LOG=/host/var/log/auth.log \
    STATE_DIR=/state \
    OUT_DIR=/out \
    INTERVAL=60

CMD ["./guard.sh"]
