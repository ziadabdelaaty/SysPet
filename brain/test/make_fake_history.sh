#!/usr/bin/env bash
# make_fake_history.sh - FAKE data, only to check that the brain runs.
# The real tests must use your stress-diary history (the TA checks this).
#
# 2.5 hours, one reading every 10 s:
#   min 40-42  and 100-102 : CPU stress (yes > /dev/null)
#   min 60-75              : memory climbs (many tabs), then closed
#   min 85-95              : disk +8% (fallocate -l 1G), then deleted
#   last 30 min            : disk fills steadily (a big download), +0.5% a minute
# Usage: ./make_fake_history.sh > fake-history.csv

awk -v seed="${SEED:-7}" 'BEGIN {
    srand(seed)
    start = 1766217600
    print "timestamp,cpu,mem,disk,load,temp"
    load = 0.3; temp = 45; disk = 62
    for (s = 0; s <= 150 * 60; s += 10) {
        min = s / 60
        cpu = 6 + rand() * 8
        if ((min >= 40 && min < 42) || (min >= 100 && min < 102)) cpu = 97 + rand() * 3
        mem = 40 + rand() * 3
        if (min >= 60 && min < 75) mem += (min - 60) * 2.3
        disk += 0.0005                                  # logs grow a little
        if (min >= 120) disk += 0.5 / 6                 # download: +0.5% per minute
        extra = (min >= 85 && min < 95) ? 8 : 0          # the 1G test file
        load = load * 0.95 + (cpu / 25) * 0.05           # load follows cpu slowly
        temp = temp * 0.9 + (42 + cpu * 0.4) * 0.1
        printf "%d,%.1f,%.1f,%.1f,%.2f,%.1f\n", start + s, cpu, mem, disk + extra, load, temp
    }
}'
