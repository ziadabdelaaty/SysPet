# The guard dog (protect)

The guard dog runs defensive checks on our own machine. If any check finds something, the pet becomes **Scared** `(O_O)!`, and the guard says what it found.

| # | Check | How | Event when |
|---|---|---|---|
| 1 | Failed logins | `/var/log/auth.log` (or `journalctl`) | `LOGIN_LIMIT` or more new failures since the last check |
| 2 | New listening ports | `ss -tuln`, compared with a saved baseline | a port that was not in the baseline |
| 3 | Unknown high-CPU processes | `ps -eo %cpu,pid,comm` | a process not in `known_processes.txt` uses `CPU_LIMIT`% or more |
| 4 | Changed files | `sha256sum -c` against saved hashes of `watch.list` | a hash is different, or the file is gone |

It also covers the container rules: the guard container is **non-root and read-only**, and `containers_check.sh` checks that all our containers are too.

## Files

| File | What it does |
|---|---|
| `guard.conf` | Settings (limits, paths). Each one can be changed with an environment variable |
| `lib.sh` | The four checks. Each prints one `check\|message` line per event |
| `check.sh` | Runs the checks once, prints the events and the mood, writes `guard.json` and `guard.log` |
| `guard.sh` | Runs `check.sh` every `INTERVAL` seconds. This is what Docker runs |
| `baseline.sh` | Accept the machine as it is now (save the ports and hashes again) |
| `known_processes.txt` | Processes allowed to use a lot of CPU |
| `watch.list` | Files whose sha256 is checked |
| `containers_check.sh` | Run on the host: is every container non-root and read-only? |
| `Dockerfile`, `compose-snippet.yml` | The guard service |
| `test/run_demo.sh` | Makes all four checks fire once, then cleans up |

## Run it

```
./check.sh            # 1st run saves the baselines, later runs check
./test/run_demo.sh    # see every check fire (safe: fake log, temp file, localhost port)
./baseline.sh         # after a change you made on purpose
./containers_check.sh # on the host, next to docker-compose.yml
```

Example from `run_demo.sh`:
```
[logins] 3 failed login attempts since the last check
[ports]  new listening port tcp:8765
[cpu]    unknown process yes (pid 12511) uses 99.6% CPU
[files]  changed or deleted: /tmp/tmp.ar1GVBfaW2/important.conf
MOOD: scared
```

## Output for the web page

`/out/guard.json` is rewritten on every check:
```json
{"time":1797785544,"mood":"scared","events":[{"check":"ports","message":"new listening port tcp:8765"}]}
```
`mood` is `ok` or `scared`. `/out/guard.log` gets one `time|check|message` line per event.

## Design choices

- **A baseline instead of a fixed list.** Every machine has different ports and files. The first run saves what is normal on our machine, and anything new is suspicious. `baseline.sh` accepts a change you made on purpose.
- **Failed logins since the last check, not in total.** Old failures in the log aren't news. The guard remembers how many lines it has read (`auth.offset`). If the log gets smaller, it was rotated, so the guard starts again from the top.
- **CPU: an allowlist, not a blocklist.** We can't know every bad program's name, but we know our normal ones. Note that `ps %cpu` is the CPU time divided by the process's lifetime, so a process that has been busy since it started shows a high value.
- **Events stay until fixed.** A new port keeps the pet scared until it is closed or accepted with `baseline.sh`. A changed file does too.
- **Container trade-off.** `pid: host` and `network_mode: host` let the guard see the host's processes and ports. In exchange it gets no root powers at all: non-root user, `read_only`, `cap_drop: ALL`, `no-new-privileges`, and every host file mounted read-only. It is **not** given the Docker socket, because that would mean root on the host. That's why `containers_check.sh` runs on the host instead.

## To do with your real machine
- [ ] Put the processes that are normal for you in `known_processes.txt` (`ps -eo %cpu,comm --sort=-%cpu | head`)
- [ ] Choose `CPU_LIMIT` and `LOGIN_LIMIT` from your stress diary
- [ ] Stress-diary test: a real failed login (`su root` with a wrong password), `python3 -m http.server 8000`, `yes > /dev/null &`, and an edit to a watched file
- [ ] `docker compose up` with the others, then `./containers_check.sh`
