"""Exercise the actual guest through its serial console, using only the standard library."""
import subprocess
import sys
from pathlib import Path

from guest import Guest


def check(qemu, kernel, image):
    import gzip
    import tempfile

    def session(disk, steps):
        args = [qemu, "-machine", "pc", "-cpu", "max", "-m", "256M", "-display", "none",
                "-nic", "none", "-monitor", "none", "-serial", "stdio", "-no-reboot",
                "-kernel", kernel, "-initrd", image, "-append",
                "console=ttyS0 quiet panic=1 rdinit=/init -- bloody-linux-boot" + (" saved" if disk else "")]
        if disk:
            args += ["-drive", f"file={disk},format=raw,if=virtio"]
        guest = Guest(args)
        try:
            guest.expect("Bloody Linux    0.1")
            guest.expect("Read-only system")
            guest.expect("Saved session" if disk else "Live session")
            guest.expect(" > ")
            for command, output in steps:
                guest.send(command)
                guest.expect(output)
                if not output.endswith(" > "):
                    guest.expect(" > ")
            guest.send("off")
            guest.expect("Goodbye.")
            assert guest.proc.wait(timeout=8) == 0
        finally:
            guest.close()

    # Settle each prompt before sending the next line, including blank defaults.
    session(None, [
        ("cat /etc/os-release", 'PRETTY_NAME="Bloody Linux 0.1"'),
        ("cat /proc/mounts", " / rootfs ro"),
        ("verify", "ok  monitor"),
        ("2", "App number or Enter"),
        ("3", "+ monitor"),
        ("3", "Switched to generation 1."),
        ("4", "Setup number or Enter"),
        ("", "Nothing changed."),
        ("monitor", "monitor is off"),
        ("setup", "Computer name"),
        ("studio", "Save short notes"),
        ("", "Work out sums"),
        ("", "View memory"),
        ("y", "Apply this setup?"),
        ("n", "Nothing changed."),
        ("setup", "Computer name"),
        ("studio", "Save short notes"),
        ("", "Work out sums"),
        ("", "View memory"),
        ("y", "Apply this setup?"),
        ("y", "studio > "),
        ("monitor", "MiB available"),
        ("calc (2 + 3) * 4", "\n20\n"),
        ("undo", "Switched to generation 1."),
        ("draft office calc", "Draft saved."),
        ("plan", "- notes"),
        ("apply", "office > "),
        ("apply", "No changes."),
        ("history", "* 4  office  [calc]"),
        ("switch 3", "studio > "),
    ])
    with tempfile.TemporaryDirectory() as work:
        state = Path(work) / "scratch.img"
        if Path("boot/empty.img.gz").is_file():
            state.write_bytes(gzip.decompress(Path("boot/empty.img.gz").read_bytes()))
        else:
            with state.open("xb") as f:
                f.truncate(64 * 1024 * 1024)
            subprocess.run(["mkfs.ext4", "-F", "-q", str(state)], check=True)
        session(state, [("name lab", "lab > "), ("notes add first boot", "Saved note 1."),
                        ("add monitor", "+ monitor"), ("remove notes", "- notes")])
        session(state, [("status", "Generation 4  lab  [calc, monitor]"),
                        ("notes", "notes is off"), ("undo", "Switched to generation 3."),
                        ("notes", "1. first boot"), ("switch 1", "bloody-linux > "),
                        ("notes", "1. first boot")])
    print("PASS  Bloody Linux live setup, immutability, apps, persistence and rollback")


if __name__ == "__main__":
    check(*sys.argv[1:])
