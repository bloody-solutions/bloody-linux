# Profile edits with long histories

At 448 saved generations, finding the next number took 7.3 µs instead of 267 µs.
A complete saved edit took 2.27 ms instead of 2.52 ms. These are native host
results. VM latency depends on the guest filesystem and the host disk.

## How it works

The original allocator lists and sorts every generation. That works with sparse
histories and requires no extra file. A small history costs little to scan.

Starting at generation 64, a successful edit records the latest number in
`/state/.profile-tip`. It costs a file and an atomic rename. The next edit
checks the hint against both active numbers, the last file and the next free
name. Reads and rollbacks still use only `active` and the numbered records.
`history` still lists all generations.

- If both active numbers are below 64, scan as before.
- If the hint is missing, malformed, behind either number, points to a missing
  file or has an occupied successor, scan again.
- If a power cut leaves a published but inactive generation, the next edit skips
  it. Publication always uses a hard link that refuses to replace an existing file.
- The manager never prunes records. If you manually import sparse records or
  delete files offline, remove `.profile-tip` so the next edit sees the new maximum.

## Reproduce

On x86-64 Linux, use Blood 0.0.30 with the release profile. Run this command
five times from the repository root with `TMPDIR` on the filesystem of interest.

```sh
BLOOD_CPU=generic BLOOD_NO_VERDICT_CACHE=1 blood test --engine native --release \
    -k "profile edit performance" --show-output
```

The [Blood benchmark](system/profile_perf_tests.blood) compares the original
allocator from `f920ffb` with the current allocator on matching histories.
Each trial warms up with one edit, then times 31 pairs in alternating order.
Each edit changes the machine name and publishes a new generation. The edit
timer includes locking, validation, durable record publication, activation,
hint maintenance and unlock. After timing, the test checks current and previous
numbers, the selected name and equality of the final histories.

Median of five trial medians on an AMD EPYC 9V45, Linux 6.18.64, ext4.
The CSV reports nanoseconds. The table uses microseconds and milliseconds.

| Initial generations | Old lookup (µs) | New lookup (µs) | Old edit (ms) | New edit (ms) |
| ---: | ---: | ---: | ---: | ---: |
| 8 | 14.842 | 16.053 | 2.029 | 2.171 |
| 128 | 77.094 | 5.949 | 2.165 | 2.263 |
| 448 | 266.946 | 7.261 | 2.515 | 2.267 |

With eight generations both paths ran the same scan. The difference shows
how variable the disk timings were. At 128 generations the faster lookup did
not produce a faster saved edit. At 448 generations the complete edit was
faster in all five trials. The standard saved disk has 512 inodes, shared by
all state files and directories.
