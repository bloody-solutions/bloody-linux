# Inspect running processes

Run `add monitor` once. Each command reads a fresh snapshot from the kernel.

| Command | What it shows |
| --- | --- |
| `monitor` | Linux release, uptime, available RAM and load averages over 1, 5 and 15 minutes |
| `ps` | User processes including the monitor itself |
| `ps 1` | PID 1, the system shell. Replace 1 with any process ID |
| `ps all` | All visible processes including kernel threads |

CPU time is cumulative user and system time in seconds. RAM is the kernel's estimate of resident memory in KiB. Shared pages can count towards more than one process. A disappearing or unreadable task may be absent from the list.

The app reads one `/proc/PID/stat` record per task. A single PID lookup skips directory enumeration. This works with Linux x86-64's 100 ticks per second for exported process counters and 4 KiB base pages. The process name comes from the kernel's short command name, with control and non-ASCII bytes replaced by question marks.

## Single-process lookup

The [Blood benchmark](apps/monitor_benchmark.blood) launches two commands against the same live test process. Both print PID, state, CPU time, resident memory and name. The monitor spells out each state and prints hundredths of a second. Procps-ng uses single-letter states and clock notation. It also offers many more columns and filters.

Run these commands from the repository root on x86-64 Linux with procps-ng installed.

```sh
make
ps --version
MONITOR_BENCH="$PWD/build/apps" BLOOD_NO_VERDICT_CACHE=1 \
  blood test --engine native --show-output -k 'process lookup performance'
```

The test alternates `build/apps monitor ps PID` and `ps -p PID -o pid,state,time,rss,comm` for one warm-up pair and 51 timed pairs. Each measurement includes launch, capturing output and exit. It checks success, the requested PID, numeric resident memory and matching names after timing.

| Run | Command | Median (ms) | Min (ms) | Max (ms) |
| --- | --- | ---: | ---: | ---: |
| 1 | monitor | 0.644 | 0.511 | 2.555 |
| 1 | procps-ng | 2.014 | 1.505 | 3.590 |
| 2 | monitor | 0.650 | 0.527 | 3.037 |
| 2 | procps-ng | 1.878 | 1.556 | 4.729 |

Measured on the same shared Linux 6.18.64 x86-64 host reporting AMD EPYC 9V45, nine virtual CPUs and 9.7 GiB RAM. The statically linked guest executable used Blood 0.0.30 with the generic CPU target. The host supplied procps-ng 4.0.4. The monitor had a lower median in this narrow lookup. These numbers include process startup and say nothing about whole-system speed or interactive latency under emulation.
