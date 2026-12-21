# lib.awk - shared by predict.awk and backtest.awk
#
# Reads two files, in this order:
#   1. thresholds.conf   lines of "metric limit method"
#   2. history.csv       header line, then one reading per line;
#                        the FIRST column is the time in epoch seconds (date +%s)
# Needs: -F',' -v H=<horizon in seconds> -v W=<window in seconds>

{ sub(/\r$/, "") }                       # accept Windows line endings too

# ---- file 1: thresholds.conf --------------------------------------------
FNR == NR {                              # true only while reading the 1st file
    sub(/^[ \t]+/, "")                   # drop leading spaces
    if ($0 == "" || $0 ~ /^#/) next      # skip blank lines and comments
    split($0, f, /[ \t]+/)
    nm++                                 # number of metrics
    name[nm] = f[1]; limit[f[1]] = f[2]; method[f[1]] = f[3]
    next
}

# ---- file 2: history.csv -------------------------------------------------
FNR == 1 {                               # header: remember which column is which
    for (i = 1; i <= NF; i++) { h = $i; gsub(/[ \t"]/, "", h); col[h] = i }
    next
}
NF > 1 {                                 # one reading
    n++
    t[n] = $1 + 0                        # time
    for (k = 1; k <= nm; k++)
        if (name[k] in col) v[name[k], n] = $(col[name[k]]) + 0
}

# ---- helpers -------------------------------------------------------------
function abs(x) { return x < 0 ? -x : x }

# predict(m, i, how): value of metric m, H seconds after reading i,
# using only readings from the last W seconds up to i.
#   how = "ma"    -> moving average of the window
#   how = "trend" -> least-squares straight line through the window, extended H ahead
#                    (falls back to the average until the window is at least half full)
# Also sets the globals AVG (window average) and SLOPE (change per second).
function predict(m, i, how,    j, c, sx, sy, sxx, sxy, x, y, d, p, span) {
    c = sx = sy = sxx = sxy = 0
    for (j = i; j >= 1 && t[j] > t[i] - W; j--) {
        x = t[j] - t[i]                  # seconds before reading i (0 or negative)
        y = v[m, j]
        c++; sx += x; sy += y; sxx += x * x; sxy += x * y
    }
    AVG = sy / c
    d = c * sxx - sx * sx                # 0 when the window has only one time
    SLOPE = (d > 0) ? (c * sxy - sx * sy) / d : 0
    span = t[i] - t[j + 1]               # seconds of data actually in the window
    if (how == "trend" && span >= W / 2) # a line through too little data is a wild guess

        p = (sy - SLOPE * sx) / c + SLOPE * H   # line value at H seconds after i
    else
        p = AVG
    return p < 0 ? 0 : p                 # no metric goes below zero
}
