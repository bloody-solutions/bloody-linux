# Bloody Linux 0.1

Start with a [scrolling desktop](DESKTOP.md) or a numbered console menu. Change your setup, see the result and restore a previous generation at any time. Your notes stay separate.

![Bloody Desktop showing Terminal and Files](desktop/screenshot.png)

All project source code is Blood, including PID 1, apps, the [BIOS loader generator](host/bios.blood), [image builder](host/build_image.blood), launcher and tests. The distribution uses the upstream Linux kernel and links its userspace against the system C library.

## First boot

Build on x86-64 Linux. For the desktop, also install SDL2 and Cairo development files and DejaVu Sans. Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30), [QEMU](https://www.qemu.org/download/) and the [build dependencies](BUILD.md). From the repository root, run

```sh
make desktop
```

The first run compiles the Blood programs, downloads a checksum-pinned Linux 6.18.62 source archive and builds the kernel. To use your own compatible kernel instead, run `KERNEL=/path/to/bzImage make desktop`.

| Start | What happens |
| --- | --- |
| `make desktop` | Opens Terminal and Files in a native window. Uses the same saved data as the console. |
| `make desktop-live` | Runs the desktop with temporary storage. |
| `make run` | Saves your setups and notes in a new 8 MiB file named `bloody-linux-data.img`. Reuses it next time. |
| `make live` | Builds and boots the BIOS disk. Changes disappear at shutdown. |

On the desktop, press **Alt + Space** to open applications, **Alt + O** for workspaces or **F1** for shortcuts. Use Settings to enable apps or restore a setup.

In the console, choose **1** to set up a computer name and pick apps. Enter accepts the current choice. Review the proposed changes before typing **y**. Press Enter at the main prompt to see the menu again.

Choose **2** to toggle an app, **3** to undo the last change, **4** to restore a saved setup or **0** to shut down. Back up the data file while the VM is off. A live session never opens it.

## Try a rollback

```text
notes add Check the greenhouse
add monitor
monitor
ps 1
history
undo
notes
```

The [process monitor](PROCESS.md) shows the CPU time and resident memory of the system shell. Undo turns monitoring off again. The note stays. Type `calc (2 + 3) * 4` to try the calculator. It uses floating-point arithmetic.

## Describe the whole setup

```text
draft studio notes monitor
plan
apply
config
history
switch 1
```

The draft sets the complete app list. This example removes the calculator if it was enabled. The draft stays in `/state/wanted.conf` until replaced. The two-line format is plain text.

```ini
name = studio
apps = notes, monitor
```

Running `apply` twice with the same configuration leaves the generation number unchanged. A generation records the name and app selection for this system image. Rollback restores those settings. It cannot change the kernel, restore user files or select different binary versions across image upgrades.

## How Bloody Linux works

- **System image.** A Blood packer builds a deterministic initramfs from an empty tree. Blood PID 1 enters a read-only bind mount and tests that a write fails. The only writable data locations are separate mounts. Use `cat /proc/mounts` to inspect them.
- **Apps.** Three Blood apps share a single static executable in a read-only store. Consecutive calls to the same app reuse its process. Switching apps or returning to the shell closes it before the next command. `verify` hashes the executable once and checks all three catalogue entries. `add` and `remove` change availability locally. The catalogue is offline and fixed at build time.
- **Generations.** The manager validates input, publishes each new configuration as a read-only numbered file, then atomically switches a record containing current and previous numbers. If the current record is damaged, it tries the previous setup or the built-in generation 1.
- **User data.** Saved sessions use a private virtio disk with a small ext2 filesystem mounted by Linux's ext4 driver. Live sessions use tmpfs. The launcher checks the data file before opening it.

## Performance

- [Boot and command measurements](PERFORMANCE.md) include VM startup, calculator launches and store verification.
- [Long histories](PROFILES.md) use a recoverable index from generation 64. Short histories keep the original directory scan.
- `BLOODY_ACCEL=kvm make run` uses hardware virtualisation on hosts with KVM access. The default is software emulation. Only software emulation was available for these tests.

## Scope

A single-user prototype for a 256 MiB x86-64 QEMU PC. Bloody Linux uses Linux 6.18.62, a custom Blood userspace and a small BIOS loader for live boot. The desktop runs on the host and talks to the guest over a private serial link. It supports the built-in tools only. There is no Wayland compositor, external package repository, Nix language, general-purpose POSIX shell, network or installer. Apps run as root within the guest. Keep the VM isolated and use trusted images and data. This build is for evaluation.

See [BUILD.md](BUILD.md) for source builds and tests. [SOURCES.md](SOURCES.md) identifies the kernel, toolchain and third-party components.
