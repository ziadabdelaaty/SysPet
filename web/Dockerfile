# The web service: status.sh joins the parts, httpd serves the page
FROM alpine:3.20

# busybox-extras has httpd, a very small web server
RUN apk add --no-cache bash busybox-extras

# normal user, not root (that is why the port is 8080 and not 80)
RUN adduser -D -u 1002 web \
 && mkdir -p /site/data \
 && chown web /site/data

WORKDIR /app
COPY status.sh history.awk moods.conf ./
COPY index.html style.css script.js /site/
COPY images /site/images

USER web
ENV HISTORY=/history/history.csv \
    BRAIN_DIR=/brain \
    GUARD_DIR=/guard \
    DATA_DIR=/site/data

CMD ["bash", "-c", "bash status.sh & exec httpd -f -p 8080 -h /site"]
