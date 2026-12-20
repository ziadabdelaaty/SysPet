# The brain (predict)

The brain reads the history the collector writes. It learns what is normal for this machine and predicts every metric 30 minutes ahead. If a prediction reaches a limit, the pet becomes **Worried** `(._.)?`, and the brain says why.

## Files

| File | What it does |
|---|---|
| `thresholds.conf` | Which metrics to watch, the limit for each, and the method (`ma` or `trend`) |
| `lib.awk` | Shared code: reads the conf and the history, plus the `predict()` function |
| `predict.awk` | Learns normal, predicts, decides the mood, writes the output |
| `predict.sh` | Runs the brain once |
| `brain.sh` | Runs `predict.sh` every `INTERVAL` seconds. This is what Docker runs |
| `backtest.awk`, `backtest.sh` | Measure which method fits our data (evidence) |
| `Dockerfile` | The brain service: Alpine, non-root user |
| `compose-snippet.yml` | The brain's part of `docker-compose.yml` |
| `test/make_fake_history.sh` | Fake data, only to check that the scripts run |

## Input: the collector's history

A CSV file with a header line. The **first column is the time in epoch seconds** (`date +%s`). The other columns are found **by name**, so their order doesn't matter and extra columns are ignored:

```
timestamp,cpu,mem,disk,load,temp
1766217600,8.4,41.2,62.0,0.31,45.2
```

The names in `thresholds.conf` must match the header.

## Output: for the web page

`/out/prediction.json` is rewritten every `INTERVAL` seconds:

```json
{"time":1766226600,"mood":"worried","reason":"disk will reach 93 (limit 90, normal 64)",
 "horizon_min":30,"metrics":[{"name":"cpu","now":10.8,"normal":12.4,"predicted":9.9,"limit":70,"method":"ma"}, ...]}
```

`mood` is `ok` or `worried`. `/out/brain.log` gets one line per prediction in the form `time|mood|reason`.

## Run it

```
./predict.sh history.csv                         # one prediction
./backtest.sh history.csv                        # which method fits?
HORIZON_MIN=5 WINDOW_MIN=3 ./backtest.sh x.csv   # short tests (e.g. a 2-min CPU stress)
OUT_DIR=out ./predict.sh history.csv             # also write out/prediction.json
```

## How it works

1. **Learn normal.** For each metric it computes the mean and standard deviation of all recorded history. The normal value appears in the reason, for example "normal 64".
2. **Look at the recent window**, the last `WINDOW_MIN` (10) minutes of readings.
3. **Predict `HORIZON_MIN` (30) minutes ahead** with the metric's method:
   - **`ma` (moving average):** the average of the window. It assumes the metric stays at its recent level.
   - **`trend`:** a least-squares straight line through the window, extended 30 minutes. It assumes the metric keeps changing at the same speed. It waits until the window is at least half full, because a line through 30 seconds of data is a wild guess.
4. **Compare with the limit.** If any prediction is at or above its limit, the mood is `worried` and the reason names the metric.

## Why these methods fit the data

Run `backtest.sh` on the stress-diary history. It replays the log, and at every reading it compares each method's prediction with what was really logged 30 minutes later.

These results are from the **fake** test data. **Replace them with your real numbers:**

| metric | moving avg | trend | last value | best |
|---|---|---|---|---|
| cpu | 7.44 | 22.89 | 8.31 | moving avg |
| disk (whole log) | 2.74 | 7.24 | 3.21 | moving avg |
| disk (while filling steadily) | 4.90 | 2.28 | 3.19 | **trend** |

How to read it:
- **CPU is spiky.** A stress test jumps from about 8% to 100% and then drops when it is killed. A trend line through a spike shoots off, so its error is about 3 times bigger. The moving average smooths spikes out, so CPU, memory and load use `ma`.
- **Disk changes slowly and steadily** (logs, downloads). While it is filling, the trend line is the most accurate. A moving average can **never predict a value it hasn't already seen**, so with `ma` the pet could only notice a full disk after it is full. That is why disk uses `trend`: the point of Worried is an early warning.
- Over the whole log, the moving average has a smaller average error on disk too, because most of the time nothing changes. The trade-off is a slightly noisier prediction in exchange for an early warning.

## What is left to do with your real data

- [ ] Set the column names in `thresholds.conf` to the collector's real header.
- [ ] Set the limits from your stress diary (DESIGN.md, choice B).
- [ ] Run `backtest.sh` on your stress-diary history and paste the table into `evidence/decisions.md` with your explanation.
- [ ] Check that `docker compose up` starts the brain and writes `prediction.json`.
