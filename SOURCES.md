# Bloody Linux build inputs

The repository contains the guest sources, BIOS loader, build and test tools, and a compressed blank filesystem used only as a benchmark fixture. The build uses the following external components.

- [Blood 0.0.30](https://github.com/anomalyco/blood/tree/v0.0.30) provides the compiler, runtime and standard library. See [notices](notices/) for its MIT licence, Unicode terms and upstream notices.
- [Linux 6.18.62](https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.62.tar.xz) is downloaded by [the kernel builder](host/build_kernel.blood). It verifies the archive against the SHA-256 value pinned from [kernel.org's checksums](https://cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc). The kernel source contains its licence and exception notices.
- The guest binaries link the build host's [GNU C Library](https://sourceware.org/glibc/) statically. Each build leaves the object files in `build/*-ir/` for relinking. [host/build_image.blood](host/build_image.blood) contains the link command.
- [QEMU](https://www.qemu.org/) runs the guest and smoke tests on the host.

To supply a different Linux kernel or rebuild from source, see [BUILD.md](BUILD.md).

The optional graphical host links to [SDL2](https://www.libsdl.org/) for display and input and [Cairo](https://www.cairographics.org/) for drawing. It uses [DejaVu Sans and Sans Mono](https://dejavu-fonts.github.io/) installed on the host. The artwork and controls are drawn in Blood.
