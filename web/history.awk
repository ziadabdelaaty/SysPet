# history.awk - summarise the collector's CSV for status.sh.
# Needs: -F',' -v SLEEP=<seconds>
# Prints one line:
#   time cpu cpu10 mem disk temp load idle_cpu history
#     cpu10    = average CPU of the last 10 seconds (one busy second is not "tired")
#     temp     = "null" when the collector wrote NA
#     idle_cpu = average CPU of the last SLEEP seconds, or 100 if we have not
#                recorded that long yet (100 = "not idle")
#     history  = JSON list, one [time,cpu,mem,disk] per minute, for the chart

{ sub(/\r$/, "") }
NR == 1 { for (i = 1; i <= NF; i++) col[$i] = i; next }

$1 ~ /^[0-9]/ {
    split($1, d, /[- :]/)                    # "2026-12-20 17:40:25"
    n++
    t[n]    = mktime(d[1] " " d[2] " " d[3] " " d[4] " " d[5] " " d[6])
    cpu[n]  = $(col["cpu_percent"])
    mem[n]  = $(col["mem_used_percent"])
    disk[n] = $(col["disk_used_percent"])
    temp    = $(col["temperature_c"])
    load    = $(col["load_1m"])
}

# average CPU over the last s seconds; also sets FIRST = time of the oldest reading used
function cpu_avg(s,    i, sum, c) {
    for (i = n; i >= 1 && t[i] > t[n] - s; i--) { sum += cpu[i]; c++; FIRST = t[i] }
    return sum / c
}

END {
    if (n == 0) exit 1
    idle = cpu_avg(SLEEP)
    if (t[n] - FIRST < SLEEP * 0.9) idle = 100

    # one point per minute, only the last hour
    for (i = 1; i <= n; i++) {
        if (t[i] < t[n] - 3600) continue
        m = int(t[i] / 60)
        if (c && m != last) add_point()
        last = m; c++; sc += cpu[i]; sm += mem[i]; sd += disk[i]
    }
    add_point()

    print t[n], cpu[n], cpu_avg(10), mem[n], disk[n], \
          (temp == "NA" ? "null" : temp), load, idle, "[" hist "]"
}

function add_point() {
    hist = hist (hist == "" ? "" : ",") \
           sprintf("[%d,%.1f,%.1f,%.1f]", last * 60, sc / c, sm / c, sd / c)
    c = sc = sm = sd = 0
}
