# The senses service: reads /proc and appends to the history every second
FROM alpine:3.20

RUN apk add --no-cache bash

# normal user, not root (guard-dog rule: non-root containers)
RUN adduser -D -u 1000 senses \
 && mkdir -p /history \
 && chown senses /history

WORKDIR /app
COPY collect.sh ./

USER senses
ENV LOG_FILE=/history/history.csv

CMD ["bash", "collect.sh"]
