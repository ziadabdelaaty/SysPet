# backtest.awk - which method fits OUR data? Used with lib.awk (see backtest.sh).
#
# Replays the history: at every reading i, each method predicts the value
# H seconds later using only the past, and we compare with what was really
# logged then. Lower average error = better fit.
# "last value" (predict no change) is the baseline a method must beat.

END {
    printf "Horizon %d min, window %d min, %d readings\n\n", H / 60, W / 60, n
    printf "%-6s %6s %12s %12s %12s   %s\n", "metric", "tests", "moving avg", "trend", "last value", "best"
    for (k = 1; k <= nm; k++) {
        m = name[k]
        if (!(m in col)) continue
        tests = e_ma = e_tr = e_last = 0
        j = 1
        for (i = 1; i <= n; i++) {
            while (j <= n && t[j] < t[i] + H) j++   # first reading at least H later
            if (j > n) break                        # no future left to check
            if (t[j] > t[i] + H + 120) continue     # gap in the log: skip this one
            real = v[m, j]
            tests++
            e_ma   += abs(predict(m, i, "ma")    - real)
            e_tr   += abs(predict(m, i, "trend") - real)
            e_last += abs(v[m, i]                - real)
        }
        if (tests == 0) { printf "%-6s %6d   (history shorter than the horizon)\n", m, 0; continue }
        e_ma /= tests; e_tr /= tests; e_last /= tests
        best = "moving avg"
        if (e_tr < e_ma)                   best = "trend"
        if (e_last < e_ma && e_last < e_tr) best = "last value"
        printf "%-6s %6d %12.2f %12.2f %12.2f   %s\n", m, tests, e_ma, e_tr, e_last, best
    }
    print "\n(numbers = average absolute error; smaller is better)"
}
