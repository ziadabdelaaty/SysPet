# predict.awk - learn "normal", predict every metric H seconds ahead,
# decide the mood. Used with lib.awk (see predict.sh).
# Optional: -v OUT=<dir> also writes prediction.json.tmp and appends to brain.log

END {
    if (n < 3) { print "brain: not enough history yet (" n " readings)"; exit 1 }
    mood = "ok"; why = ""; json = ""; used = 0
    for (k = 1; k <= nm; k++) {
        m = name[k]
        if (!usable(m)) continue         # not in the history file, or NA
        used++

        # learn "normal": mean and standard deviation over the whole history
        s = ss = 0
        for (i = 1; i <= n; i++) { s += v[m, i]; ss += v[m, i] * v[m, i] }
        mean = s / n
        sd = ss / n - mean * mean; sd = (sd > 0) ? sqrt(sd) : 0

        # predict from the newest reading
        p = predict(m, n, method[m])
        printf "%-5s now %6.1f | normal %6.1f +/- %-5.1f | trend %+7.1f/h | in %d min: %6.1f (%s, limit %s)\n", \
               m, v[m, n], mean, sd, SLOPE * 3600, H / 60, p, method[m], limit[m]

        if (p >= limit[m]) {
            mood = "worried"
            why = why (why == "" ? "" : "; ") \
                  sprintf("%s will reach %.0f (limit %s, normal %.0f)", m, p, limit[m], mean)
        }
        json = json (json == "" ? "" : ",") \
               sprintf("{\"name\":\"%s\",\"now\":%.2f,\"normal\":%.2f,\"predicted\":%.2f,\"limit\":%s,\"method\":\"%s\"}", \
                       m, v[m, n], mean, p, limit[m], method[m])
    }
    if (used == 0) {                     # never say "ok" without reading anything
        print "brain: no metric from thresholds.conf is in the history header"
        exit 1
    }
    if (why == "") why = "nothing reaches a limit in the next " H / 60 " min"
    print "MOOD: " mood " - " why

    if (OUT != "") {
        printf "{\"time\":%d,\"mood\":\"%s\",\"reason\":\"%s\",\"horizon_min\":%d,\"metrics\":[%s]}\n", \
               t[n], mood, why, H / 60, json > (OUT "/prediction.json.tmp")
        printf "%d|%s|%s\n", t[n], mood, why >> (OUT "/brain.log")
    }
}
