# First saved session

The Blood launcher creates a blank 8 MiB ext2 disk before the first saved session. The previous launcher decompressed a template with GNU gzip. The goal is to remove this runtime dependency without slowing down initialisation. We measure elapsed time to produce the same file on the same host and require byte-for-byte compatibility.

## Reproduce

Run from the repository root with the host build tools and GNU gzip installed.

```sh
blood --version
gzip --version
make benchmark
```

[The benchmark](host/build_benchmark.blood) copies the original 8,347-byte [fixture](boot/empty.img.gz) into a temporary directory. It compares two child processes.

- The Blood host command `blank PATH` builds the filesystem in memory, writes and syncs a private file, then links it into place without replacing an existing session.
- `gzip -d -k PATH.gz` reads the fixture and writes the uncompressed disk alongside it. The fixture stays in place. No extra sync or publication step is requested.

The monotonic timer runs from process launch through exit. After every trial, the harness checks the size and SHA-256 against the original disk, then removes the result. These checks and cleanup are outside the timed interval. It discards one warm-up pair and alternates the order over 20 measured pairs. The median averages the two middle readings. CSV output uses nanoseconds and bytes.

## Results

Linux 6.18.64 x86-64 on a shared VM reporting AMD EPYC 9V45, nine virtual CPUs and 9.7 GiB of RAM. Blood 0.0.30 used the generic CPU target and LLVM 19.1.7. GNU gzip was version 1.13. Both runs used the full Blood host executable.

| Run | Writer | Median (ms) | Min (ms) | Max (ms) |
| --- | --- | ---: | ---: | ---: |
| 1 | Blood | 13.653 | 9.987 | 18.764 |
| 1 | GNU gzip | 34.343 | 31.119 | 43.003 |
| 2 | Blood | 11.102 | 9.582 | 25.323 |
| 2 | GNU gzip | 33.800 | 31.478 | 41.001 |

All outputs were 8,388,608 bytes and matched the original digest. The Blood medians were lower by about 21 and 23 ms. The direct writer allocates the full disk in memory and supports one specific layout. GNU gzip streams arbitrary templates and can accommodate layout changes without recompilation. This comparison covers first-time disk creation only. VM scheduling, caches and storage affect timings. Existing saved sessions skip this step.
