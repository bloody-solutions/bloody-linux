# Bloody Desktop

Run `make desktop-live` to try it without saving anything. Run `make desktop` for a persistent session. Both need the [desktop build dependencies](BUILD.md#graphical-desktop) and a graphical Linux host.

![Workspace overview with live app previews](desktop/overview.png)

Open Calculator with **Alt + Space**, type `calc` and press Enter. Evaluate `6 * 7`. Press **Alt + Right** to bring Files into view. The other windows keep their widths. Press **Alt + Shift + Down** to move Files to the next workspace. **Alt + O** shows the result.

## Navigation

Use Alt or Super as Mod. Use the other modifier or the on-screen controls if the host intercepts a shortcut.

| Keys | Action |
| --- | --- |
| Mod + Space or tap Super | Search applications |
| Mod + Left / Right | Focus a tile and scroll it into view |
| Mod + Up / Down | Switch vertical workspaces |
| Mod + Shift + arrows | Reorder tiles horizontally or move one between workspaces |
| Mod + S | Stack two tiles in a column or split them again |
| Mod + R / F | Cycle column widths or maximise the focused tile |
| Mod + Q | Close a tile |
| Mod + Enter / E | Open Terminal or Files |
| Mod + O or click the active app name | Open the workspace overview |
| Mod + 1 to 7 | Jump to an existing workspace |
| F1 / Escape | Show shortcuts or dismiss a panel |

Scroll inside a window to read its contents. Shift + wheel moves between tiles. Mod + wheel moves between workspaces. A spare workspace is always available below the occupied ones. Each application has one window, so reopening one focuses it.

## What runs where

- **Linux guest.** PID 1 serves the built-in commands on a private serial link. Terminal accepts `help`, `ls /`, `cat /etc/os-release`, `status`, `history`, `undo` and other Bloody Linux commands. It has no POSIX shell. Files previews readable guest text. Paths containing spaces are unsupported.
- **Guest state.** Enable System in Settings to see per-process data. Select an earlier setup to restore the computer name and enabled apps. Notes stay on the separate state volume. Saved sessions use the console's disk. Live sessions discard changes.
- **Linux host.** A Blood client draws the panels, tiles, icons and wallpapers with Cairo and uses SDL2 for a native window and input. The calendar follows the host clock. Click the sliders to switch wallpapers, hide the dock or disable animations. These display preferences reset at shutdown.
- **Limits.** Commands run one at a time. A slow guest can briefly stall the interface. Use one session per saved disk. Shut down from the power menu before moving the disk. Use trusted images only.

## Design choices

[niri](https://github.com/niri-wm/niri) offers scrolling columns for ordinary Wayland clients. Its compositor needs a working graphics and input stack. [Dux](https://duxlabs.dev/) offers modular desktop panels and controls. Its shell requires a compatible desktop session. This test image boots to a serial console.

Bloody Desktop borrows the navigation and panel ideas. It works with the existing guest and keeps app selection and rollback two clicks away. There is no in-guest Wayland compositor or support for third-party windows yet. Neither upstream project is bundled.

## Measurements

Run `make desktop-smoke` with QEMU. The test boots a fresh VM, reads the guest release file through Files, switches a wallpaper, launches Calculator, saves a note, enables monitoring and rolls back. It captures the actual desktop and panels under `build/`.

| Workload | Optimised | Baseline |
| --- | ---: | ---: |
| 1440 × 900 Terminal and Files frame, including SDL upload | 6.520 ms with cached wallpaper | 117.929 ms with wallpaper rebuilt |
| 64 pointer probes across six tiles | 2.679 µs direct walk | 9.099 µs building tile lists |

The [render test](desktop/perf.blood) alternates the same scene in both modes. The table shows medians of nine pairs after a warm-up pair. Caching three ARGB surfaces costs about 15 MiB. SDL used its dummy video driver. These numbers exclude display latency and cannot predict physical screen refresh rates.

Run the second test from `desktop/` with `BLOOD_CPU=generic blood bench -k layout --samples 9 --warmup-ms 100 --min-ms 30`. Both algorithms use the [same points](desktop/layout_benchmark.blood). The results compare implementations inside Bloody Desktop. No niri or Dux performance comparison was run.

Test host reported AMD EPYC 9V45, x86-64 Linux 6.18.64, Blood 0.0.30, SDL 2.32.4, Cairo 1.18.4 and QEMU 10.0.2 with software emulation. The 256 MiB guest used a precompiled Linux 6.18.62 kernel.
