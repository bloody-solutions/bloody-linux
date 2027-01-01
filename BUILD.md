# Building Bloody Linux

Run commands from the checkout root on x86-64 Linux. Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) with its standard library, Clang 19, GCC with static glibc and libm, GNU Make and binutils. For booting, install QEMU with x86 system emulation. If Clang is versioned, set both `CLANG` and `BLOOD_CC` to its absolute path. Set `QEMU` to select another emulator executable.

## Build with a local kernel

Use a compatible x86-64 bzImage in a regular file. It needs built-in support for a gzip initramfs, the 8250 console, devtmpfs, procfs, sysfs, tmpfs, virtio PCI block devices and ext4.

```sh
export KERNEL=/path/to/bzImage
make check
make disk
make smoke
make run
```

- `make` builds two static guest executables (`init` and `apps`) and a host packer. The [Blood build tool](host/build_image.blood) creates the app catalogue and compresses the initramfs into `build/bloody-linux.cpio.gz`.
- `make check` runs the guest and host tests, type checks, lint and an independent [archive check](host/archive.blood). These checks work without a Linux kernel image or QEMU.
- `make disk` builds the kernel when needed and writes `build/bloody-linux.img`. The [BIOS encoder](host/encoder.blood) resolves labels for the [loader](host/bios.blood). The [disk builder](host/disk.blood) checks setup headers and pads each transfer independently.
- `make smoke` boots the BIOS disk, a direct live guest and four saved sessions on a temporary disk. It checks read-only mounts, setup, app activation, rollback, process statistics, note persistence and a reboot with over 64 saved generations.
- `make run` saves changes in `bloody-linux-data.img`. Use `make live` for a disposable BIOS boot or `make direct` for a temporary direct kernel boot.
- `make benchmark` compares the new disk initialiser to GNU gzip. See [measurements](BENCHMARKS.md).
- `make clean` removes the build directory, including downloaded sources. It keeps the saved session.

## Build the upstream kernel

Without a `KERNEL` override, `make disk` runs the [Blood kernel builder](host/build_kernel.blood) if needed. Install curl, tar, xz, bash, bc, flex, bison, Perl, Python 3, libelf and OpenSSL development headers for the upstream kernel build. Use a checkout path without spaces.

```sh
JOBS=4 make kernel
make live
```

The builder verifies the Linux 6.18.62 archive against a pinned SHA-256 value, applies [kernel.config](kernel.config) over tinyconfig, checks each selection and runs Kbuild. To start offline, provide the original archive at `build/linux-6.18.62.tar.xz`. The resulting kernel goes into `build/bzImage`.

The tests used a precompiled Linux 6.18.62 kernel with QEMU 10.0.2. The source download and full Kbuild run remain unverified. Static linking may warn about optional dynamic loading paths in the Blood runtime. The guest ships no shared libraries.

## Run a built disk elsewhere

Copy the built image to another QEMU machine, including Windows. Run the following in the directory containing the image for a live session.

```text
qemu-system-x86_64 -machine pc -cpu max -m 256M -display none -nic none -monitor none -serial stdio -boot c -drive file=bloody-linux.img,if=ide,format=raw,snapshot=on
```

## Graphical desktop

Add SDL2 2.0.18 or newer, Cairo and DejaVu Sans including Mono on the host. On Debian the development packages are `libsdl2-dev`, `libcairo2-dev` and `fonts-dejavu-core`. The console targets build independently of these packages.

- `make desktop-check` runs the Blood desktop tests, type checker and linter.
- `make desktop-smoke` boots a temporary VM, runs a graphical test with SDL's dummy driver and writes PNGs into `build/`.
- `make desktop-live` opens a window with disposable data. `make desktop` shares the console's saved disk. Shut down the first session before switching modes.

See [Bloody Desktop](DESKTOP.md) for controls, limitations and measurements.
