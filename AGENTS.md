- Before starting work, read and follow the [Bloody Solutions guidelines](https://github.com/bloody-solutions/.github/blob/main/AGENTS.md).
- If offline, use `AGENTS.md` from a local clone of `bloody-solutions/.github`.

## Build and test

- Use Blood 0.0.30 and Clang 19 on x86-64 Linux. See [BUILD.md](BUILD.md).
- Run `make check` for native tests, type checking, lint and initramfs verification.
- Run `make` to build the initramfs or `make disk` to build the bootable image.
- Run `make smoke` for archive and QEMU checks. Set `KERNEL` to reuse a compatible kernel.
- For desktop changes, install the optional dependencies in [BUILD.md](BUILD.md). Run `make desktop-smoke` with QEMU and inspect the captures in `build/`.
