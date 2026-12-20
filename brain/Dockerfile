# The brain service: small Alpine image with bash (awk comes with busybox)
FROM alpine:3.20

RUN apk add --no-cache bash

# run as a normal user, not root (guard-dog rule: non-root containers)
RUN adduser -D -u 1000 brain \
 && mkdir -p /out \
 && chown brain /out

WORKDIR /app
COPY predict.sh brain.sh backtest.sh lib.awk predict.awk backtest.awk thresholds.conf ./
RUN chmod +x *.sh

USER brain
ENV HISTORY=/history/history.csv \
    OUT_DIR=/out \
    INTERVAL=30 \
    HORIZON_MIN=30 \
    WINDOW_MIN=10

CMD ["./brain.sh"]
