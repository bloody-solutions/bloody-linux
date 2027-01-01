# Guest performance

The compressed initramfs shrank from 1,813,764 to 1,093,948 bytes (39.7%).
The BIOS disk, including the same Linux kernel, shrank from 11,584,000 to
10,863,104 bytes. The fixed-size data disk is unchanged.

## App startup

Three separate binaries were easy to replace individually, but each carried
a copy of the static runtime. The [shared executable](apps/main.blood)
trades independent binary updates for a smaller image and a single digest
calculation during `verify`. Profiles still enable each app separately.

The [shell](system/session.blood) starts a separate process on the first
request to an enabled app. Consecutive requests reuse it, with a ten-second
response deadline and a 1 MiB reply limit. A different app, a shell command
or a configuration change closes it. A failed request is never replayed
automatically. This matters when an operation could already have saved data.

## Reproduce

Use the same compiler, linker and kernel for both builds. Set `KERNEL` to an
absolute path. Start at the current repository root with a clean build.

```sh
export KERNEL=/absolute/path/to/bzImage
git worktree add --detach ../before f920ffb95c3ecbd8eb2e4133859a03f65851980e
make -C ../before disk
make disk
build/host bench-guest ../before/build/bloody-linux.img
```

[The Blood benchmark](host/vm_benchmark.blood) launches each BIOS disk
in a fresh QEMU process. It waits for the prompt, sends 12 `calc 6 * 7`
commands, then three `verify` commands. Every command waits for the expected
answer and next prompt. There is one warm-up pair and seven timed pairs
per run, alternating order. Times include serial I/O and host scheduling.

Both builds used Blood 0.0.30, generic x86-64, LLVM 19, static glibc 2.41
and the same Kata Containers 6.18.62-216 kernel. QEMU 10.0.2 used a PC,
one TCG CPU (max), 256 MiB RAM, an IDE snapshot and no network.
The shared Linux 6.18.64 host reported AMD EPYC 9V45, nine virtual CPUs
and 9.7 GiB RAM. Batch medians below are milliseconds.

| Workload | Image | Run 1 | Run 2 |
| --- | --- | ---: | ---: |
| Boot | Before | 2928.053 | 2585.341 |
| Boot | Current | 3017.408 | 2494.410 |
| 12 calculations | Before | 114.064 | 94.176 |
| 12 calculations | Current | 69.347 | 52.740 |
| 3 store checks | Before | 92.892 | 88.745 |
| 3 store checks | Current | 69.091 | 64.338 |

Repeated calculations took 39% and 44% less time. Rechecking the store
took 26% and 28% less time. Startup was slower in the first run and faster
in the second. There was no consistent boot improvement. These results
include emulation and serial traffic. They do not measure hardware speed.

See [profile edits](PROFILES.md) and [process lookup](PROCESS.md) for
separate native host benchmarks.
