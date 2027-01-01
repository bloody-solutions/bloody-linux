# Building Bloody Linux

Use x86-64 Linux and a checkout path without spaces. Run commands at the repository root as an ordinary user.

## Dependencies

- Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) with its standard library, Clang 19, GCC with static glibc and libm, GNU make, GNU binutils, coreutils and gzip.
- The default kernel build needs curl, tar, xz, bash, bc, flex, bison, Perl, Python 3, libelf and OpenSSL development headers.
- For tests and booting, install Python 3 and QEMU with x86 system emulation.

If Clang is installed as `clang-19`, set both `CLANG` and `BLOOD_CC` to its absolute path. Set `QEMU` to choose another QEMU binary.

## Build and run

```sh
make check
make disk
make smoke
make live
```

- `make check` runs the Blood tests natively, followed by type checking and lint. The filesystem tests need the native engine.
- `make` builds four static guest executables and a host packer, then creates `build/bloody-linux.cpio.gz`. The packer checks ELF headers, app digests and archive paths.
- `make disk` builds the kernel if needed, then combines it with the initramfs and BIOS loader in `build/bloody-linux.img`.
- `make smoke` checks the archive with an independent reader, then boots a live guest and two saved sessions using a temporary disk. It tests cancellation, configuration changes, app activation, rollback and note persistence.
- `make live` boots the BIOS disk. `make run` boots the kernel directly and saves changes in `bloody-linux-data.img`.
- `make clean` removes the entire build directory, including downloaded kernel sources. It keeps your saved session.

On Windows, copy the Linux-built `bloody-linux.img` to `build/` and run `start.cmd` with QEMU on PATH for a live session.

## Kernel choices

`make kernel` builds Linux 6.18.62 in `build/bzImage`. The build verifies the kernel.org archive with SHA-256, applies [the configuration fragment](tools/kernel.config) to tinyconfig and checks the resulting options. Set `JOBS` to choose the number of kernel build workers. The default is four. For an offline build, put the original tarball in `build/linux-6.18.62.tar.xz` first.

To skip the kernel build, use a compatible x86-64 bzImage in a path without spaces. The kernel needs built-in support for a gzip initramfs, the 8250 serial console, devtmpfs, procfs, sysfs, tmpfs, virtio PCI block devices and ext4.

```sh
export KERNEL=/path/to/bzImage
make disk smoke
sh start.sh live
```

The guest and both boot paths were tested on Linux 6.18.62 with QEMU software emulation using a supplied kernel. The source kernel recipe was syntax-checked only. The Windows launcher is untested.

## Build tools

The default build uses Clang to compile Blood's LLVM output. For a host with libLLVM 19, the optional driver below compiles the IR directly.

```sh
mkdir -p build
cc -O2 tools/llvm19.c -lLLVM-19 -o build/llvm19
LLVM_OBJECT="$PWD/build/llvm19" make disk
```

The static glibc link can warn about dynamic loading in the Blood runtime. The guest contains no shared libraries. Check dependencies before adding apps that use dynamic loading.

To generate a new blank state template, run `tools/blank.py` with Python 3.10+ from an empty temporary directory. It creates `empty.img` exclusively. Compress the file with `gzip -n -9` and copy it to `boot/empty.img.gz`. Existing saved sessions never use the template again.
