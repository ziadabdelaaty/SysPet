# SysPet

Operating Systems Project. Kajo is a cat that shows how your computer feels.

## Run it

With Docker:

```bash
docker compose up --build
```

Without Docker (Ubuntu or WSL):

```bash
./run.sh
```

Then open <http://localhost:8080>. `Ctrl+C` stops everything.

## How the parts connect

```
collector/collect.sh  -->  history.csv  -->  brain/predict.sh  -->  prediction.json --\
                                 \------------------------------------------------------>  web/status.sh  -->  status.json  -->  the page
guard/check.sh        -->  guard.json  ------------------------------------------------/
```

| Part | Folder | Owner |
|---|---|---|
| Senses: reads CPU, memory, disk, network, load, temperature | `collector/` | (write the name) |
| Brain: predicts trouble in the next 30 minutes | `brain/` | (write the name) |
| Guard dog: failed logins, new ports, unknown high-CPU processes, changed files | `guard/` | (write the name) |
| Face: the page, `status.sh` (mood rules, alerts), `docker-compose.yml` | `web/` | (write the name) |

## Moods

The first rule that is true wins. The limits are in `web/moods.conf`.

| Mood | When |
|---|---|
| Scared `(O_O)!` | the guard dog reports an event |
| Feverish `(>_<)` | CPU temperature is high; without a sensor (WSL, VM), memory is almost full |
| Tired `(-_-)z` | CPU or load is high |
| Hungry `(o_o)~` | the disk is almost full |
| Worried `(._.)?` | the brain predicts a problem |
| Sleeping `(u_u)` | almost no CPU use for 5 minutes |
| Happy `(^_^)` | none of the above |

## Make the pet change its mood

```bash
for i in $(seq $(nproc)); do yes > /dev/null & done     # Tired after about 10 seconds
killall yes                                             # back to Happy
python3 -m http.server 9999 --bind 127.0.0.1            # Scared within 30 seconds (Ctrl+C to end)
```

On a big disk, 1 GB does not move the percentage. To show Hungry, lower the limit:
`DISK_HUNGRY=1 ./run.sh`

Check all seven moods with made-up readings: `./web/test/all_moods.sh`
